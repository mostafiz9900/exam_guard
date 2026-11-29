# 2026-11-29 — ESP32 node health + identify (firmware 1.2.0)

## Audit (owner: real ESP32 connects)
Already done: BLE setup wizard + web fallback, BLE + Wi-Fi AP scanning, sightings every 2 s, host-side alerts, offline detection, hall map with self-calibration, self-healing Wi-Fi/hub, LED states.
Missing (no new hardware): health, identify, probe sniffing, node-moved alert, remote restart/setup, OTA. Owner picked health + identify.

## Changes
- firmware/esp32/src/main.cpp: v1.2.0; `status` every 10 s + after welcome (fw, up, wrssi, heap kB, ble, wifi); `identify` → `LedMode::identify` (~8 Hz, max 30 s). README updated.
- hall_models: `NodeHealth`, `NodeWifiQuality`, `compareVersions`, `latestFirmware`.
- hall_protocol: `nodeStatus`, `identify`, encode/decode.
- hall_view_model: `HallState.nodeHealth`; host relays node status (node peers only), members apply; pruned when a node leaves; `identifyNode` (host direct, member via host).
- sensor_nodes_screen: `_LiveNodeTile` with health chips, warnings, 💡 button; LED guide row; 21 keys en/bn/ar.
- tools/fake_node.dart: sends status, prints identify.

## Verification
- `pio run`: SUCCESS, RAM 17.4%, flash 42.0%.
- `flutter analyze`: 0 issues. `flutter test`: 971 passed (11 new).
- Screenshots en/bn/ar light/dark: no overflow.
- Not yet verified on the real board — owner to flash with `pio run -t upload`.
