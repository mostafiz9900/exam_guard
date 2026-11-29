# Task: ESP32 Wi-Fi probe-request sniffing (backlog #1)
**Added By**: mostafiz9900 (with Claude)
**Date Added**: 2026-11-29
**Priority**: 🔴 High
**Module**: firmware/esp32, hall, scanner, node_setup
**Estimated Effort**: Medium
**Assigned To**: mostafiz9900
**Completed By**: mostafiz9900
**Completed Date**: 2026-11-29

## Description
Catch phones with Bluetooth off but Wi-Fi on, from the probe requests they send.

## Acceptance Criteria
- [x] Firmware 1.3.0: promiscuous mode, probe requests (subtype 0x40) collected, strongest 40 ≥ -85 dBm sent every 2 s as `probes`
- [x] Separate `probes` message type, so old apps don't read them as BLE
- [x] Shown as "Phone Wi-Fi signal", never room equipment, never presented as a phone count
- [x] Host alerts at ≥ -65 dBm with a 2 min per-node cooldown (MAC randomisation)
- [x] Probe and sighting batches replace only their own entries
- [x] Health shows phone Wi-Fi signal activity
- [ ] Flashed and checked on the real board (owner to do)

## Summary
`HallProtocol.decodeProbes/encodeProbes`, `ScannedDeviceModel.isWifiProbe/wifiProbeType`,
`NodeAlertTracker` probe rules, labels in en/bn/ar, fake node sends probes. Tests added.
Log: .claude/tasks/logs/2026-11-29-esp32-wifi-probe-sniffing.md
