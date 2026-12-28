<#
.SYNOPSIS
  Creates the account for a new employee, or for several from a CSV file.

.DESCRIPTION
  Builds the username (first initial + last name, with a number if it is taken), creates the
  account, adds the department groups, and sets a random temporary password that must be
  changed at first login. The password is shown once and never logged.

.EXAMPLE
  .\New-Hire.ps1 -FirstName Nina -LastName Cole -Department Sales -Title 'Sales Associate' -Ticket HD-003
.EXAMPLE
  Import-Csv .\new-hires.example.csv | .\New-Hire.ps1 -Ticket HD-003
#>
[CmdletBinding(SupportsShouldProcess)]
param(
  [Parameter(Mandatory, ValueFromPipelineByPropertyName)][ValidatePattern("^[A-Za-z' -]+$")][string]$FirstName,
  [Parameter(Mandatory, ValueFromPipelineByPropertyName)][ValidatePattern("^[A-Za-z' -]+$")][string]$LastName,
  [Parameter(Mandatory, ValueFromPipelineByPropertyName)][ValidateSet('HR', 'Sales', 'Finance', 'IT')][string]$Department,
  [Parameter(Mandatory, ValueFromPipelineByPropertyName)][string]$Title,
  [string]$Ticket = 'none'
)
begin {
  $ErrorActionPreference = 'Stop'
  Import-Module ActiveDirectory
  Import-Module "$PSScriptRoot\HelpDesk.psm1" -Force
  $domain = Get-ADDomain
  $staff  = "OU=Staff,OU=HelpDeskLab,$($domain.DistinguishedName)"
}
process {
  $clean = ($LastName -replace '[^A-Za-z]').ToLower()
  $base  = $FirstName.Substring(0, 1).ToLower() + $clean.Substring(0, [Math]::Min(17, $clean.Length))
  $sam = $base; $n = 2
  while (Get-ADUser -Filter "SamAccountName -eq '$sam'") { $sam = "$base$n"; $n++ }

  # Two people with the same name can't share an OU, so the account name gets the username too.
  $name = "$FirstName $LastName"
  if ($sam -ne $base) { $name = "$name ($sam)" }

  if (-not $PSCmdlet.ShouldProcess("$FirstName $LastName as '$sam' in $Department", 'Create account')) { return }

  $password = New-TemporaryPassword
  New-ADUser -Name $name -GivenName $FirstName -Surname $LastName -DisplayName "$FirstName $LastName" `
    -SamAccountName $sam -UserPrincipalName "$sam@$($domain.DNSRoot)" -Department $Department -Title $Title `
    -Path $staff -AccountPassword (ConvertTo-SecureString $password -AsPlainText -Force) `
    -ChangePasswordAtLogon $true -Enabled $true
  'AllStaff', "Dept-$Department" | ForEach-Object { Add-ADGroupMember $_ -Members $sam }
  Write-HelpDeskLog -Action 'NewHire' -Username $sam -Ticket $Ticket -Details "$Department / $Title"

  [pscustomobject]@{ Username = $sam; Name = "$FirstName $LastName"; Department = $Department; TemporaryPassword = $password }
}
