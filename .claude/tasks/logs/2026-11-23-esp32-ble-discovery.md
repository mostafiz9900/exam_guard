# 2026-11-23 — ESP32 BLE discovery recheck

## Finding
- The firmware and app use the same `Pahara-Setup-*` name and setup service UUID.
- The node setup wizard started BLE scanning without requesting its runtime Bluetooth permissions.
- The shared BLE service stops scanning when Android Location is off, but the node setup wizard did not listen for `scanProblem`, leaving the empty search state without a useful explanation.

## Changes
- Request scan permissions before starting discovery and expose denied/permanently denied states in the wizard.
- Surface Location/GPS scan blockers and link to the relevant system settings.
- Update English, Bengali and Arabic strings and add regression tests.
- Correct the module note's stale advertised-name example.

## Verification
- `flutter test test/features/node_setup/node_setup_view_model_test.dart test/features/node_setup/node_setup_screens_test.dart`
- `flutter analyze` on the changed Dart files
- Physical ESP32/phone discovery was not available to verify in this environment.
