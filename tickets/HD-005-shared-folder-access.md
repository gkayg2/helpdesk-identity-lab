# HD-005: No access to the Sales folder

*Lab exercise, worked 2026-12-28 (times are Eastern). The people and company are fictional.*

| | |
|---|---|
| **Reported by** | Derek Holt, moved from HR to Sales |
| **Priority** | Low |
| **Status** | Resolved |

## Problem
Derek moved from HR to Sales and needs the Sales shared folder.

## What I checked
1. Folder access in this company comes from department groups, so I checked which groups Derek was in.
2. He was still in Dept-HR and was not in Dept-Sales.

## Cause
His groups were not updated when he changed departments.

## Fix
Added him to Dept-Sales and removed him from Dept-HR at 2:06 PM.

## How I confirmed it
His group list now shows Dept-Sales and no longer shows Dept-HR. He signed in on WS01 at 2:08 PM, after the change, so the new groups applied to his session.

## Prevention or follow-up
Group changes only apply at the next sign-in, so tell the user to sign out and back in. Always remove the old group too, or people keep access they no longer need.
