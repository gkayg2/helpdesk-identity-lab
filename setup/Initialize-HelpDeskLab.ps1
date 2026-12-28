<#
.SYNOPSIS
  Builds the practice company inside the lab domain. Run once, on dc01, as a domain admin.

.DESCRIPTION
  Creates, under one new OU (OU=HelpDeskLab), so nothing else in the domain is touched:
    - OUs for staff, groups and disabled accounts
    - a security group per department, plus AllStaff
    - an account lockout policy that applies ONLY to AllStaff
    - a shared folder per department that only that department can open
    - six fictional employees
  Safe to run again: anything that already exists is left alone.

.EXAMPLE
  .\Initialize-HelpDeskLab.ps1
  Prompts for the starting password given to the six employees.
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory)][securestring]$InitialPassword,
  [string]$ExpectedDomain = 'lab.local',
  [string]$ShareRoot = 'C:\DepartmentShares'
)
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

$domain = Get-ADDomain
if ($domain.DNSRoot -ne $ExpectedDomain) {
  throw "This is '$($domain.DNSRoot)', not the lab domain '$ExpectedDomain'. Stopping."
}
$dn     = $domain.DistinguishedName
$nb     = $domain.NetBIOSName
$root   = "OU=HelpDeskLab,$dn"
$staff  = "OU=Staff,$root"
$groups = "OU=Groups,$root"
$departments = 'HR', 'Sales', 'Finance', 'IT'

# --- OUs ---
function Add-LabOU($Name, $Path) {
  if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$Name'" -SearchBase $Path -SearchScope OneLevel)) {
    New-ADOrganizationalUnit -Name $Name -Path $Path -ProtectedFromAccidentalDeletion $false
    Write-Host "Created OU $Name"
  }
}
Add-LabOU 'HelpDeskLab' $dn
'Staff', 'Groups', 'Disabled' | ForEach-Object { Add-LabOU $_ $root }

# --- Groups ---
foreach ($name in @('AllStaff') + ($departments | ForEach-Object { "Dept-$_" })) {
  if (-not (Get-ADGroup -Filter "Name -eq '$name'")) {
    New-ADGroup -Name $name -GroupScope Global -GroupCategory Security -Path $groups
    Write-Host "Created group $name"
  }
}

# --- Lockout policy: a fine-grained policy, so only AllStaff gets it ---
if (-not (Get-ADFineGrainedPasswordPolicy -Filter "Name -eq 'HelpDeskLab-Lockout'")) {
  New-ADFineGrainedPasswordPolicy -Name 'HelpDeskLab-Lockout' -Precedence 10 `
    -LockoutThreshold 5 -LockoutObservationWindow '00:15:00' -LockoutDuration '00:30:00' `
    -MinPasswordLength 12 -ComplexityEnabled $true -PasswordHistoryCount 5 `
    -MinPasswordAge '0.00:00:00' -MaxPasswordAge '90.00:00:00' -ReversibleEncryptionEnabled $false
  Add-ADFineGrainedPasswordPolicySubject 'HelpDeskLab-Lockout' -Subjects 'AllStaff'
  Write-Host 'Created lockout policy: 5 wrong passwords locks the account for 30 minutes'
}

# --- Employees ---
$employees = @(
  @{ First = 'Maria';  Last = 'Santos';  Dept = 'HR';      Title = 'HR Coordinator' }
  @{ First = 'Derek';  Last = 'Holt';    Dept = 'HR';      Title = 'Recruiter' }
  @{ First = 'Priya';  Last = 'Raman';   Dept = 'Sales';   Title = 'Account Executive' }
  @{ First = 'Tom';    Last = 'Becker';  Dept = 'Sales';   Title = 'Sales Associate' }
  @{ First = 'Alicia'; Last = 'Grant';   Dept = 'Finance'; Title = 'Accountant' }
  @{ First = 'Sam';    Last = 'Whitlow'; Dept = 'IT';      Title = 'IT Technician' }
)
foreach ($e in $employees) {
  $sam = ($e.First.Substring(0, 1) + $e.Last).ToLower()
  if (Get-ADUser -Filter "SamAccountName -eq '$sam'") { continue }
  New-ADUser -Name "$($e.First) $($e.Last)" -GivenName $e.First -Surname $e.Last `
    -DisplayName "$($e.First) $($e.Last)" -SamAccountName $sam -UserPrincipalName "$sam@$($domain.DNSRoot)" `
    -Department $e.Dept -Title $e.Title -Path $staff -AccountPassword $InitialPassword -Enabled $true
  'AllStaff', "Dept-$($e.Dept)" | ForEach-Object { Add-ADGroupMember $_ -Members $sam }
  Write-Host "Created employee $sam ($($e.Dept))"
}

# --- Department shares: \\dc01\HR and so on. NTFS permissions do the real work. ---
foreach ($d in $departments) {
  $path = Join-Path $ShareRoot $d
  if (-not (Test-Path $path)) {
    New-Item -ItemType Directory -Path $path -Force | Out-Null
    Set-Content (Join-Path $path 'welcome.txt') "If you can read this, you have access to the $d share."
  }
  icacls $path /inheritance:r /grant 'SYSTEM:(OI)(CI)F' 'BUILTIN\Administrators:(OI)(CI)F' "$nb\Dept-${d}:(OI)(CI)M" | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "Could not set permissions on $path" }
  if (-not (Get-SmbShare -Name $d -ErrorAction SilentlyContinue)) {
    New-SmbShare -Name $d -Path $path -FullAccess 'BUILTIN\Administrators' -ChangeAccess "$nb\Dept-$d" | Out-Null
    Write-Host "Created share \\$env:COMPUTERNAME\$d"
  }
}
Write-Host 'Help desk lab is ready.'
