# 2026-11-29 — ESP32 Wi-Fi probe sniffing (firmware 1.3.0)

## Why
Catch phones with Bluetooth off but Wi-Fi on (backlog #1). Owner approved.

## Changes
- firmware main.cpp: promiscuous mgmt filter, probe-request parser (own MAC / multicast / weak dropped, locally-administered flag), `gProbes` map (max 200, EMA RSSI), `probes` message every 2 s (strongest 40, sent even empty), `status.probe`. Started on every Wi-Fi connect. v1.3.0.
- scanner model: `probeIdPrefix`, `isWifiProbe`, `wifiProbeType` ("Smartphone Wi-Fi Probe"), `address` strips prefix, displayName "Phone Wi-Fi signal (..)". room_equipment excludes probes. Labels `scan_type_phone_probe` / `scan_short_phone_probe`.
- hall_protocol: `probes`, `decodeProbes`, `encodeProbes`; NodeHealth.probeCount.
- hall_view_model: node-only `probes` relayed + applied; sightings/probe batches replace only their own entries; host raises probe alerts through NodeAlertTracker.
- node_alert_tracker: probes need ≥ -65 dBm, 2 s, 2-min per-node cooldown.
- sensor_nodes_screen: "N phone Wi-Fi signals" chip. fake_node: probe phone after 40 s, new MAC every 20 s. README.

## Verification
- `pio run`: SUCCESS, RAM 17.4%, flash 42.1%.
- `flutter analyze`: 0 issues. `flutter test`: 978 passed.
- Not yet verified on the real board.
