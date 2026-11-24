# 2026-11-24 — ESP32 node setup host IP auto-fill

## Finding
- When setting up an ESP32 sensor node on a shared Wi-Fi router (not the host phone's hotspot), leaving `hub` empty made the node connect to `WiFi.gatewayIP()` (the router, e.g. `192.168.0.1:47800`) instead of the host phone, failing with `errno: 104, Connection reset by peer`.
- As a result, the node never joined the hall hub, so Sensor Nodes and Hall Map showed zero live nodes/devices.

## Changes
- Inject `ILocalAddressLookup` into `NodeSetupRepository` (`localHostIp()`).
- Populate `NodeSetupState.suggestedHub` on connect from `hallViewModelProvider.invite?.host` (when hosting) or `localHostIp()` (fallback).
- Pre-fill the `Host phone address` controller in `NodeSetupScreen` (`_WifiStep`) from `suggestedHub` when no draft exists.
- Add unit and widget tests covering hosted invite IP, local Wi-Fi fallback IP, and form submission.
- Update `.claude/modules/node_setup.md` changelog.

## Verification
- `.fvm/flutter_sdk/bin/flutter analyze --no-pub` — 0 issues.
- `.fvm/flutter_sdk/bin/flutter test test/features/node_setup/node_setup_view_model_test.dart test/features/node_setup/node_setup_screens_test.dart` — 51/51 passed.
