# Shared helpers for the help desk scripts.

function Get-LabUser {
  <# Finds an employee, and refuses anyone outside OU=HelpDeskLab (admins, service accounts...). #>
  param([Parameter(Mandatory)][string]$Username)
  if ($Username -notmatch '^[A-Za-z0-9._-]+$') { throw "'$Username' is not a valid username." }
  $base = "OU=HelpDeskLab,$((Get-ADDomain).DistinguishedName)"
  $user = Get-ADUser -Filter "SamAccountName -eq '$Username'" -SearchBase $base -Properties `
    LockedOut, AccountLockoutTime, Enabled, PasswordExpired, AccountExpirationDate, LastBadPasswordAttempt, badPwdCount, MemberOf, Department, DisplayName
  if (-not $user) { throw "No employee '$Username' in the help desk OU. Check the spelling." }
  $user
}

function New-TemporaryPassword {
  <# 16 random characters with every type included. Look-alikes such as O/0 and l/1 are left out. #>
  $sets = 'ABCDEFGHJKLMNPQRSTUVWXYZ', 'abcdefghijkmnpqrstuvwxyz', '23456789', '!@#%*?'
  $rng  = New-Object System.Security.Cryptography.RNGCryptoServiceProvider
  $next = {
    param([int]$Max)
    $b = New-Object byte[] 4
    $rng.GetBytes($b)
    [int]([BitConverter]::ToUInt32($b, 0) % $Max)
  }
  $chars = @(foreach ($s in $sets) { $s[(& $next $s.Length)] })
  $all = -join $sets
  while ($chars.Count -lt 16) { $chars += $all[(& $next $all.Length)] }
  for ($i = $chars.Count - 1; $i -gt 0; $i--) {
    $j = & $next ($i + 1)
    $chars[$i], $chars[$j] = $chars[$j], $chars[$i]
  }
  $rng.Dispose()
  -join $chars
}

function Write-HelpDeskLog {
  <# Appends one line per action, so there is a record of who did what and for which ticket. #>
  param([string]$Action, [string]$Username, [string]$Ticket, [string]$Details)
  $dir = Join-Path (Split-Path $PSScriptRoot -Parent) 'logs'
  New-Item -ItemType Directory -Path $dir -Force | Out-Null
  [pscustomobject]@{
    Time = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'; Technician = "$env:USERDOMAIN\$env:USERNAME"
    Ticket = $Ticket; Action = $Action; Username = $Username; Details = $Details
  } | Export-Csv (Join-Path $dir 'helpdesk-actions.csv') -Append -NoTypeInformation
}

Export-ModuleMember -Function Get-LabUser, New-TemporaryPassword, Write-HelpDeskLog
