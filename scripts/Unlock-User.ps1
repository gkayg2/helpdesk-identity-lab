<#
.SYNOPSIS
  Shows why an employee can't log in, and unlocks the account if a lockout is the cause.

.DESCRIPTION
  Locked, disabled and expired look the same to the caller ("I can't log in") but need
  different fixes. This checks all three first and only unlocks an account that is locked.
  It also shows which computer caused the lockout: an unfamiliar one can mean someone is
  guessing the password.

.EXAMPLE
  .\Unlock-User.ps1 msantos -CheckOnly
.EXAMPLE
  .\Unlock-User.ps1 msantos -Ticket HD-001
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory, Position = 0)][string]$Username,
  [string]$Ticket = 'none',
  [switch]$CheckOnly
)
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
Import-Module "$PSScriptRoot\HelpDesk.psm1" -Force

$user = Get-LabUser $Username
$expired = $user.AccountExpirationDate -and $user.AccountExpirationDate -lt (Get-Date)

# Event 4740 = "a user account was locked out". Property 0 is the user, 1 the computer.
# The event can be written a moment after the lockout, so for a locked account keep looking
# for up to 10 seconds, and ignore events left over from an earlier lockout.
$since = if ($user.LockedOut -and $user.AccountLockoutTime) { $user.AccountLockoutTime.AddSeconds(-5) } else { [datetime]::MinValue }
$giveUp = (Get-Date).AddSeconds(10)
do {
  $lockout = Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = 4740 } -MaxEvents 200 -ErrorAction SilentlyContinue |
    Where-Object { $_.Properties[0].Value -eq $user.SamAccountName -and $_.TimeCreated -ge $since } | Select-Object -First 1
  $keepLooking = $user.LockedOut -and -not $lockout -and (Get-Date) -lt $giveUp
  if ($keepLooking) { Start-Sleep -Seconds 1 }
} while ($keepLooking)

[pscustomobject]@{
  User = "$($user.DisplayName) ($($user.SamAccountName))"; Department = $user.Department
  Locked = $user.LockedOut; Disabled = -not $user.Enabled
  AccountExpired = [bool]$expired; PasswordExpired = $user.PasswordExpired
  LastBadPassword = $user.LastBadPasswordAttempt
  LastLockout = $(if ($lockout) { $lockout.TimeCreated })
  LockoutSource = $(if ($lockout) { $lockout.Properties[1].Value })
} | Format-List | Out-Host

if (-not $user.Enabled) { Write-Warning 'Account is DISABLED. Do not re-enable it without checking with HR or the manager.' }
if ($expired)           { Write-Warning 'Account has EXPIRED. Confirm the end date with the manager.' }
if ($user.PasswordExpired) { Write-Warning 'Password is expired or must be changed. The user needs to set a new one.' }

if (-not $user.LockedOut) { Write-Host 'Not locked out, so there is nothing to unlock.'; return }
if ($CheckOnly)           { Write-Host 'Locked out. Run again without -CheckOnly to unlock.'; return }

Unlock-ADAccount $user
if ((Get-LabUser $Username).LockedOut) { throw 'The account is still locked.' }
Write-HelpDeskLog -Action 'Unlock' -Username $user.SamAccountName -Ticket $Ticket -Details "Lockout source: $(if ($lockout) { $lockout.Properties[1].Value } else { 'unknown' })"
Write-Host "Unlocked $($user.SamAccountName)." -ForegroundColor Green
