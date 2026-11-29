# Task: ESP32 node health + Identify blink (backlog #3)
**Added By**: mostafiz9900 (with Claude)
**Date Added**: 2026-11-29
**Priority**: 🟡 Medium
**Module**: firmware/esp32, hall, node_setup
**Estimated Effort**: Medium
**Assigned To**: mostafiz9900
**Completed By**: mostafiz9900
**Completed Date**: 2026-11-29

## Description
Nodes report their own health to the hall, and invigilators can make a node's LED blink to find it.

## Acceptance Criteria
- [x] Firmware 1.2.0 sends `status` every 10 s: firmware version, uptime, Wi-Fi RSSI, free heap, BLE/Wi-Fi counts
- [x] Host relays health to every phone; a phone can't fake a node's health
- [x] Sensor nodes screen shows Wi-Fi quality, uptime, counts, firmware/outdated, and weak-Wi-Fi/low-memory/stale warnings
- [x] 💡 Identify: phone → host → node; LED flickers 10 s (capped 30 s); works from host and member phones
- [x] Translations en/bn/ar; protocol extended without a version bump
- [ ] Battery/power warning — needs hardware (backlog #7)
- [ ] Flashed and checked on the real board (owner to do)

## Summary
New `status`/`identify` messages in `HallProtocol`, `NodeHealth` model, `HallState.nodeHealth`,
`HallViewModel.identifyNode`, `_LiveNodeTile` on the Sensor nodes screen, LED guide row,
fake_node.dart and README updated. Tests added; suite and analyzer clean.
Log: .claude/tasks/logs/2026-11-29-esp32-node-health-identify.md
