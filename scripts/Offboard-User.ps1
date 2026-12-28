<#
.SYNOPSIS
  Shuts off access for an employee who is leaving.

.DESCRIPTION
  Disables the account, replaces the password with a random one, removes every group, and moves
  the account to the Disabled OU. It is disabled, not deleted, so files and history are kept and
  the groups it had are written to the log in case the change has to be reversed.

.EXAMPLE
  .\Offboard-User.ps1 tbecker -Ticket HD-004 -WhatIf     # show what would happen
.EXAMPLE
  .\Offboard-User.ps1 tbecker -Ticket HD-004             # asks before doing it
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
  [Parameter(Mandatory, Position = 0)][string]$Username,
  [Parameter(Mandatory)][string]$Ticket
)
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
Import-Module "$PSScriptRoot\HelpDesk.psm1" -Force

$user   = Get-LabUser $Username
$groups = @($user.MemberOf | ForEach-Object { (Get-ADGroup $_).Name })
if (-not $PSCmdlet.ShouldProcess("$($user.DisplayName) ($Username); groups: $($groups -join ', ')", 'Disable account and remove access')) { return }

# Disable first: if a later step fails, the person is already locked out.
Disable-ADAccount $user
Set-ADAccountPassword $user -Reset -NewPassword (ConvertTo-SecureString (New-TemporaryPassword) -AsPlainText -Force)
foreach ($g in $user.MemberOf) { Remove-ADGroupMember $g -Members $user -Confirm:$false }
Set-ADUser $user -Description "Offboarded $(Get-Date -Format yyyy-MM-dd), ticket $Ticket"
Move-ADObject $user -TargetPath "OU=Disabled,OU=HelpDeskLab,$((Get-ADDomain).DistinguishedName)"
Write-HelpDeskLog -Action 'Offboard' -Username $user.SamAccountName -Ticket $Ticket -Details "Removed from: $($groups -join '; ')"

$after = Get-LabUser $Username
if ($after.Enabled -or $after.MemberOf.Count) { throw "Offboarding is incomplete. Check $Username by hand." }
Write-Host "$Username is disabled. Removed from: $($groups -join ', ')" -ForegroundColor Green
