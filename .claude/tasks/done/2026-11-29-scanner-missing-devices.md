# Task: Scanner — some devices missing from the live list
**Added By**: mostafiz9900
**Date Added**: 2026-11-29
**Priority**: 🔴 High
**Module**: scanner
**Estimated Effort**: Small
**Assigned To**: mostafiz9900
**Completed By**: mostafiz9900
**Completed Date**: 2026-11-29

## Description
On a real phone some BLE devices never showed in the Wireless Scanner.

## Acceptance Criteria
- [x] BLE devices that are on but not connected/paired are listed (test with fake flutter_blue_plus wrapper)
- [x] Two devices of the same model are both listed
- [x] Real random-address rotation still collapses into one card
- [x] Full suite (982) and analyzer clean
- [ ] Re-checked on a real phone (owner to do)

## Summary
Root cause: `_rotatedFrom` let any same-name/same-fingerprint address replace an entry silent ≥5 s.
Fix: `ScannedDeviceModel.mayRotate` (only resolvable private addresses, or iOS UUIDs) and a
15 dB RSSI window. Explained limits: "All targets" excludes Classic BT by design; idle Android
phones and connected earbuds don't advertise.
Log: .claude/tasks/logs/2026-11-29-scanner-missing-devices.md
