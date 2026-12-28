<#
.SYNOPSIS
  From the laptop: copies this project to C:\HelpDesk on dc01 and opens a PowerShell session there.

.DESCRIPTION
  Asks for a domain admin login; nothing is stored. The lab IP must be in WinRM TrustedHosts
  (MiniSOC's lab\setup_dc_access.ps1 does that once).
#>
[CmdletBinding()]
param([string]$ComputerName = '192.168.60.20', [pscredential]$Credential = (Get-Credential -Message 'Lab domain admin'))
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$session = New-PSSession -ComputerName $ComputerName -Authentication Negotiate -Credential $Credential
Invoke-Command $session { New-Item -ItemType Directory C:\HelpDesk -Force | Out-Null }
Copy-Item "$repo\setup", "$repo\scripts" -Destination C:\HelpDesk -ToSession $session -Recurse -Force
Invoke-Command $session { Set-ExecutionPolicy -Scope Process Bypass -Force; Set-Location C:\HelpDesk\scripts }
Enter-PSSession $session
