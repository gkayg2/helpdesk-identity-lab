# Ticket guide

Seven scenarios to work on dc01 and ws01. For each one: cause the problem, investigate it as if you didn't know the cause, fix it, confirm it, then write it up from `tickets/TEMPLATE.md`.

Commands run in the dc01 session opened by `setup/Connect-Lab.ps1`, unless a step says ws01.

## HD-001: "My account is locked" (Maria Santos, HR)
- **Cause it:** on ws01, sign in as `LAB\msantos` with a wrong password six times.
- **Check:** `.\Unlock-User.ps1 msantos -CheckOnly`. Is it locked, disabled or expired? Which computer caused it?
- **Fix:** `.\Unlock-User.ps1 msantos -Ticket HD-001`
- **Confirm:** Maria signs in on ws01.
- **Think about:** what would make you suspect an attack instead of a typo?

## HD-002: "I forgot my password" (Alicia Grant, Finance)
- **Check:** confirm who is calling first. A password reset is a common social engineering target.
- **Fix:** `Set-ADAccountPassword agrant -Reset` (asks for the new password), then `Set-ADUser agrant -ChangePasswordAtLogon $true`
- **Confirm:** Alicia signs in on ws01 and is made to choose a new password.

## HD-003: New hire (Nina Cole, Sales)
- **Fix:** `.\New-Hire.ps1 -FirstName Nina -LastName Cole -Department Sales -Title 'Sales Associate' -Ticket HD-003`
- **Confirm:** Nina signs in on ws01, changes the password, and opens `\\dc01\Sales` but not `\\dc01\HR`.

## HD-004: Employee leaving (Tom Becker, Sales)
- **Check:** `.\Offboard-User.ps1 tbecker -Ticket HD-004 -WhatIf`
- **Fix:** the same command without `-WhatIf`
- **Confirm:** Tom can't sign in on ws01, and `Get-ADUser tbecker -Properties MemberOf` shows a disabled account with no groups.
- **Think about:** why disable instead of delete?

## HD-005: "I can't open the Sales folder" (Derek Holt, moved from HR to Sales)
- **See it:** as Derek on ws01, open `\\dc01\Sales`. Access is denied.
- **Check:** `Get-ADPrincipalGroupMembership dholt | Select-Object Name`
- **Fix:** `Add-ADGroupMember Dept-Sales -Members dholt` and `Remove-ADGroupMember Dept-HR -Members dholt`
- **Confirm:** Derek signs out and back in, since group changes apply at sign-in. Sales opens and HR no longer does.
- **Think about:** why remove the old group?

## HD-006: "My PC can't reach the company network" (ws01)
- **Cause it (ws01, PowerShell as administrator):**
  ```powershell
  $if = (Get-NetIPAddress -IPAddress 192.168.60.30).InterfaceIndex
  Set-DnsClientServerAddress -InterfaceIndex $if -ServerAddresses 192.168.60.99
  Clear-DnsClientCache
  ```
- **Check (ws01):** `ping 192.168.60.20` works, but `Resolve-DnsName _ldap._tcp.dc._msdcs.lab.local -Type SRV` fails. The network is fine and name lookup is not. `ipconfig /all` shows the wrong DNS server.
- **Fix (ws01):** `Set-DnsClientServerAddress -InterfaceIndex $if -ServerAddresses 192.168.60.20`, then `Clear-DnsClientCache`
- **Confirm (ws01):** the lookup works and `Test-ComputerSecureChannel` returns `True`.

## HD-007: Security: an admin account nobody requested
- **Cause it:**
  ```powershell
  New-ADUser svc_update2 -Enabled $true -AccountPassword (Read-Host 'Password' -AsSecureString)
  Add-ADGroupMember 'Domain Admins' -Members svc_update2
  ```
- **Detect (laptop, MiniSOC's `lab` folder):** `.\run_minisoc.ps1 -Hours 1`. Expect MS-012, "Newly Created Account Granted Admin Rights", as CRITICAL.
- **Investigate:** who created it, when, and is there a ticket for it? Events 4720 (created) and 4728 (added to a group) in dc01's Security log answer the first two.
- **Contain:** `Disable-ADAccount svc_update2`, then `Remove-ADGroupMember 'Domain Admins' -Members svc_update2`
- **Confirm:** `Get-ADGroupMember 'Domain Admins'` no longer lists it.
- **Think about:** why disable first and delete later?
