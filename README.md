# Help Desk + Identity Lab

A practice IT help desk for a small fictional company, running on an Active Directory domain in my home lab. I use it to work through common support problems, automate account tasks with PowerShell, and connect everyday account management to security monitoring.

> This is a home lab. The company, employees and tickets are fictional.

## What it covers

| Area | In this lab |
|---|---|
| Active Directory | OUs, users, security groups, a fine-grained lockout policy |
| Account support | Lockouts, password resets, disabled and expired accounts |
| Onboarding and offboarding | Scripted, with an action log |
| Access control | Department shares with group-based NTFS and SMB permissions |
| Networking | Diagnosing a workstation that can't find the domain (DNS) |
| Security | Detecting an unauthorized admin account with [MiniSOC](https://github.com/gkayg2/minisoc) |

## Lab layout

```mermaid
flowchart LR
    L[Laptop<br/>PowerShell + MiniSOC] -- WinRM --> D
    W[ws01<br/>Windows 11<br/>employee PC] -- login, DNS, file shares --> D[dc01<br/>Windows Server 2022<br/>Active Directory, DNS]
    D -- Security event log --> L
```

Both VMs sit on an isolated host-only network. The domain itself is built by the lab in the MiniSOC repo.

## Scripts

| Script | What it does |
|---|---|
| `setup/Initialize-HelpDeskLab.ps1` | Builds the company: departments, groups, employees, shares, lockout policy |
| `setup/Connect-Lab.ps1` | Copies the scripts to dc01 and opens a session there |
| `scripts/Unlock-User.ps1` | Shows why someone can't log in, and unlocks the account if it is locked |
| `scripts/New-Hire.ps1` | Creates one new employee, or many from a CSV file |
| `scripts/Offboard-User.ps1` | Disables a leaver's account and removes their access |

Design choices:

- **They only touch the practice company.** The help desk scripts refuse any account outside `OU=HelpDeskLab`, including administrators.
- **Diagnose before fixing.** Locked, disabled and expired accounts look the same to the caller but need different fixes.
- **Offboarding disables instead of deleting**, and logs the groups removed, so a mistake can be reversed.
- **No stored passwords.** Temporary passwords are random, shown once, never logged, and must be changed at first login.

## Quick start

With `dc01` and `ws01` running, from the laptop:

```powershell
.\setup\Connect-Lab.ps1
```

Then, in the dc01 session it opens:

```powershell
..\setup\Initialize-HelpDeskLab.ps1          # once
.\Unlock-User.ps1 msantos -CheckOnly
.\New-Hire.ps1 -FirstName Nina -LastName Cole -Department Sales -Title 'Sales Associate' -Ticket HD-003
.\Offboard-User.ps1 tbecker -Ticket HD-004 -WhatIf
```

## Worked tickets

| Ticket | Problem | Cause |
|---|---|---|
| [HD-001](tickets/HD-001-account-locked.md) | Employee can't sign in | Account locked after repeated wrong passwords |
| [HD-005](tickets/HD-005-shared-folder-access.md) | Employee can't open a department folder | Groups not updated after a department change |
| [HD-007](tickets/HD-007-unauthorized-admin.md) | Security alert: new admin account | Unauthorized account added to Domain Admins |

[docs/ticket-guide.md](docs/ticket-guide.md) has all seven practice scenarios: how to cause each problem, what to check, and how to confirm the fix. New tickets start from [the template](tickets/TEMPLATE.md).
