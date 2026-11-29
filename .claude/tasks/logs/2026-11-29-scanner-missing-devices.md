# 2026-11-29 — Scanner: some devices missing from the live list

## Report
User tested on a real phone: some BLE devices never appeared in the Wireless Scanner.

## Cause
`ScannerViewModel._rotatedFrom` treated any new address with the same name (or same
nameless fingerprint) as a "rotated" address of an entry silent ≥5 s, and replaced it.
Two devices of the same model (two smart bands, two pairs of the same earbuds, nameless
Apple/Samsung devices) — or one slow/weak advertiser — kept replacing each other, so one
was always missing.

## Fix
- `ScannedDeviceModel.mayRotate`: only resolvable private addresses (first hex digit 4–7)
  rotate; public/static MACs never do. Non-MAC ids (iOS UUIDs) still may.
- `_rotatedFrom` requires both addresses `mayRotate` and RSSI within 15 dB (`_rotationRssiWindow`).

## Tests
`test/features/scanner_provider_test.dart` — group "two devices of the same model are both
listed" (3 tests). Full suite 982 passing, analyzer clean.

## Not changed (explained to user)
- "All targets" excludes Classic Bluetooth by design (404ceac); they are under the Classic BT chip.
- Android phones with Bluetooth on but not in "visible" mode advertise nothing — no scanner sees them.
- Earbuds/watches connected to another phone often stop advertising.
