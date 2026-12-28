# HD-007: Security: admin account nobody requested

*Lab exercise, worked 2026-12-28 (times are Eastern). The people and company are fictional.*

| | |
|---|---|
| **Reported by** | MiniSOC alert MS-012 |
| **Priority** | Critical |
| **Status** | Resolved |

## Problem
MiniSOC raised a CRITICAL alert, "Newly Created Account Granted Admin Rights".

## What I checked
1. The MiniSOC report showed three related alerts at 2:12:36 PM (19:12:36 UTC):

   | Alert | Severity | Meaning |
   |---|---|---|
   | MS-010 | Low | Account `svc_update2` was created |
   | MS-011 | High | It was added to a privileged group |
   | MS-012 | Critical | Both happened to the same new account |

2. The Windows Security log agreed: event 4720 (account created) and event 4728 (added to Domain Admins) in the same second.
3. Both were done by `LAB\vagrant`, an existing admin account. There was no ticket asking for a new admin.

## Cause
I created the account on purpose for this exercise. In a real incident, this is a common way for an attacker to keep access (MITRE ATT&CK T1136.002 and T1098).

## Fix
At 2:17 PM, disabled the account and then removed it from Domain Admins.

## How I confirmed it
Domain Admins lists only `Administrator`. The account was later deleted.

## Prevention or follow-up
Each alert alone could be normal IT work. Together, on a brand new account with no ticket, they need a response. In a real incident I would escalate right away, treat the account that created it as compromised too, and keep the rogue account disabled as evidence instead of deleting it.
