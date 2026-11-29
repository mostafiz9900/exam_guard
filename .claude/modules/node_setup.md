# Module: node_setup (ESP32 sensor nodes)

**Confidence**: high (unit + widget tests; owner confirmed a real ESP32 connects 2026-11-29; health/identify (fw 1.2.0) built 2026-11-29 — RAM 17.4%, flash 42.0% — awaiting on-board test; earlier compile 2026-11-21 with PlatformIO 6.2 — RAM 17.4%, flash 41.9% of huge_app, no warnings in main.cpp; JSON keys match hall_protocol.dart; not yet tried on real hardware)

## What
- `/nodes` **SensorNodesScreen**: header (live/offline), hall readiness (host button), node list (live + offline, dismiss), "Add a sensor node", guide cards (what to buy, firmware install, LED, placement), node key.
- `/nodes/add` **NodeSetupScreen** wizard: Power → Find (BLE scan for `Pahara-Setup-*`) → Wi-Fi (networks the node sees, password, name, advanced host address) → node tests live (send / join Wi-Fi / reach host / save) → Done (waits for the node in the hall, offers hosting).
- Each live node row (`_LiveNodeTile`) shows **health** from the node's `status` report (firmware 1.2.0+, every 10 s): Wi-Fi quality (strong ≥ -65 / OK ≥ -75 / weak), uptime, BLE/Wi-Fi heard, firmware (+ "update to" when older than `NodeHealth.latestFirmware`). Warnings: weak Wi-Fi, low memory (< 30 kB), stale (> 35 s). Older firmware → "Waiting for health report (needs 1.2.0)".
- 💡 **Identify** button per node → `HallViewModel.identifyNode` → hub sends `identify` → LED flickers ~8 Hz for 10 s (max 30). Member phones ask the host, which forwards.
- Dashboard **SensorNodesTile** (features/dashboard): none → "Set up"; live count + devices heard; offline → red. Offline nodes moved here from HallLinkTile.
- Not in `requireActiveSession`: nodes can be set up before an exam.

## Files
- model/node_setup_protocol.dart — UUIDs, encode/decode, statuses (mirror of firmware "Setup" section)
- repository/node_setup_repository.dart — `nearbyNodes()` (scan owner `node_setup`), `connect()` → `NodeSetupLink` (rescan, apply → status stream), last SSID
- view_model/node_setup_view_model.dart — steps, draft (memory only), validation (WPA2 ≥ 8)
- core: services/bluetooth/i_ble_gatt.dart + ble_gatt_impl.dart (flutter_blue_plus GATT)
- firmware/esp32/src/main.cpp (runSetup), README, tools/fake_node.dart

## Tests
test/features/node_setup/ — fakes mimic the firmware (node_fakes.dart).
Screenshots: `NODE_SHOTS=<dir> flutter test test/features/node_setup/node_setup_screens_test.dart`

## Changelog
- 2026-11-01 created (Bluetooth setup, sensor nodes screen, dashboard tile, fake node tool)
- 2026-11-23 fixed BLE discovery permission gating and surfaced Android Location scan blockers
- 2026-11-24 auto-fill host phone IP (`suggestedHub`) during node setup so shared Wi-Fi nodes reach the host phone instead of the router gateway
- 2026-11-24 add Sensor nodes tab (`ScannerViewMode.nodes` + `ScannerNodesPanel`) next to List / Radar map in Wireless Scanner with live badge count, filter support, and quick Open Hall Map button
- 2026-11-29 firmware 1.2.0: node health report (`status`) + identify blink (`identify`); `NodeHealth` model in hall_models, health chips + 💡 button on Sensor nodes screen, LED guide row, fake_node sends status. Protocol stays v1 (unknown types ignored both ways).
- 2026-11-29 firmware 1.3.0: Wi-Fi probe sniffing (promiscuous, own channel) → `probes` message every 2 s (even empty); app decodes into `probe:<MAC>` Wi-Fi devices (`ScannedDeviceModel.wifiProbeType`, "Phone (Wi-Fi signal)"), never room equipment, shown in lists + hall map; host alerts via NodeAlertTracker (≥ -65 dBm, 2 s confirm, 2-min cooldown per node). Health chip "N phone Wi-Fi signals". `NodeHealth.latestFirmware` = 1.3.0. Awaiting on-board test.

