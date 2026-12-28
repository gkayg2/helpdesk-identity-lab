# HD-001: Account locked out

*Lab exercise, worked 2026-12-28 (times are Eastern). The people and company are fictional.*

| | |
|---|---|
| **Reported by** | Maria Santos, HR |
| **Priority** | Medium |
| **Status** | Resolved |

## Problem
Maria couldn't sign in to her PC, and Windows said her account was locked.

## What I checked
1. Ran `Unlock-User.ps1 msantos -CheckOnly`. The account was locked, but not disabled or expired.
2. The server log showed five wrong passwords in a row at 1:48 PM, then the lockout (event 4740).
3. The lockout came from WS01, Maria's own PC, so nothing pointed to someone else guessing her password.

## Cause
Too many wrong passwords. The company policy locks an account after 5.

## Fix
1. Unlocked the account at 1:50 PM with `Unlock-User.ps1 msantos -Ticket HD-001`.
2. She still had the wrong password, so I also reset it.

## How I confirmed it
Maria signed in on WS01 at 1:55 PM with the new password.

## Prevention or follow-up
Unlocking doesn't help if the user has forgotten the password, so ask about that first. If the lockout had come from a computer Maria doesn't use, I would report it as a possible attack before unlocking her.
