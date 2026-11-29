// Hall link protocol: invites, message round-trips, tolerant decoding.

import 'package:exam_guard/features/hall/model/hall_models.dart';
import 'package:exam_guard/features/hall/repository/hall_protocol.dart';
import 'package:exam_guard/features/scanner/model/new_device_alert.dart';
import 'package:exam_guard/features/scanner/model/scanned_device_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HallInvite', () {
    test('round-trips through the QR text', () {
      const invite = HallInvite(
        host: '192.168.43.1',
        port: 47800,
        token: 'ABCD2345',
        room: '12/B',
      );
      final parsed = HallInvite.parse(invite.encode())!;
      expect(parsed.host, '192.168.43.1');
      expect(parsed.port, 47800);
      expect(parsed.token, 'ABCD2345');
      expect(parsed.room, '12/B');
      expect(parsed.socketUri.toString(), 'ws://192.168.43.1:47800');
    });

    test('rejects anything else', () {
      for (final text in [
        '',
        'https://example.com',
        'pahara://join?h=1.2.3.4&p=0&t=X',
        'pahara://join?h=1.2.3.4&p=47800',
        'pahara://other?h=1.2.3.4&p=47800&t=X',
      ]) {
        expect(HallInvite.parse(text), isNull, reason: text);
      }
    });
  });

  test('members round-trip; malformed entries are skipped', () {
    const m = HallMember(
      id: 'P-1',
      name: 'Rahim',
      kind: HallMemberKind.node,
      isHost: false,
    );
    final json = HallProtocol.encodeMembers([m]);
    (json['members']! as List).add({'name': 'no id'});
    expect(HallProtocol.decodeMembers(json), [m]);
  });

  test('sightings round-trip with transport, tx power and names', () {
    final at = DateTime.fromMillisecondsSinceEpoch(1760000000000);
    final d = ScannedDeviceModel(
      id: 'AA:BB',
      name: 'Buds',
      manufacturer: 'Anker',
      deviceType: 'Smart Earpiece / Audio',
      rssi: -61,
      txPower: 4,
      lastSeen: at,
      firstSeen: at,
    );
    final json = HallProtocol.encodeSightings('P-1', [d]);
    expect(HallProtocol.typeOf(json), HallProtocol.sightings);
    expect(HallProtocol.fromOf(json), 'P-1');
    final back = HallProtocol.decodeSightings(json).single;
    expect(back.id, 'AA:BB');
    expect(back.name, 'Buds');
    expect(back.rssi, -61);
    expect(back.txPower, 4);
    expect(back.deviceType, 'Smart Earpiece / Audio');
    expect(back.transport, DeviceTransport.ble);
    expect(back.lastSeen, at);
  });

  test('nameless devices travel without a made-up name', () {
    final d = ScannedDeviceModel(
      id: 'AA:CC',
      name: '',
      rssi: -70,
      lastSeen: DateTime.now(),
      firstSeen: DateTime.now(),
    );
    final back = HallProtocol.decodeSightings(
      HallProtocol.encodeSightings('P-1', [d]),
    ).single;
    expect(back.hasName, isFalse);
  });

  test('bad sighting items are dropped, not fatal', () {
    final list = HallProtocol.decodeSightings({
      't': 'sightings',
      'items': [
        'junk',
        {'id': 'X'},
        {'id': 'OK', 'rssi': -50, 'tx': 'wifi'},
      ],
    });
    expect(list.single.id, 'OK');
    expect(list.single.transport, DeviceTransport.wifi);
  });

  test('raw node sightings are classified with the phone rules', () {
    final list = HallProtocol.decodeSightings({
      't': 'sightings',
      'items': [
        // AirPods proximity pairing: Apple company id, type 0x07.
        {
          'id': 'AA:00:00:00:00:01',
          'rssi': -55,
          'tx': 'ble',
          'mfid': 0x004C,
          'mfb': 0x07,
        },
        {
          'id': 'AA:00:00:00:00:02',
          'name': 'soundcore R50i',
          'rssi': -60,
          'tx': 'ble',
        },
        {
          'id': 'wifi:AA:00:00:00:00:03',
          'name': 'AndroidAP_1234',
          'rssi': -50,
          'tx': 'wifi',
        },
      ],
    });
    expect(list[0].manufacturer, 'Apple Inc.');
    expect(list[0].deviceType, contains('Audio'));
    expect(list[0].displayName, startsWith('AirPods'));
    expect(list[1].deviceType, contains('Audio'));
    expect(list[2].deviceType, contains('Hotspot'));
  });

  test('alerts round-trip', () {
    final a = NewDeviceAlert(
      deviceId: 'AA:BB',
      displayName: 'Buds',
      deviceType: 'Smart Earpiece / Audio',
      transport: DeviceTransport.classic,
      rssi: -58,
      detectedAt: DateTime.fromMillisecondsSinceEpoch(1760000000000),
    );
    final back = HallProtocol.decodeAlert(HallProtocol.encodeAlert('P-2', a))!;
    expect(back.deviceId, a.deviceId);
    expect(back.transport, DeviceTransport.classic);
    expect(back.detectedAt, a.detectedAt);
    expect(HallProtocol.decodeAlert({'alert': 'x'}), isNull);
  });

  group('node status', () {
    final at = DateTime(2026, 11, 29, 10);

    test('round-trips', () {
      final h = NodeHealth(
        firmware: '1.2.0',
        uptime: const Duration(minutes: 90),
        wifiRssi: -61,
        freeHeapKb: 140,
        bleCount: 9,
        wifiCount: 4,
        receivedAt: at,
      );
      final back = HallProtocol.decodeNodeStatus(
        HallProtocol.encodeNodeStatus('N-1', h),
        receivedAt: at,
      );
      expect(back, h);
      expect(back!.wifiQuality, NodeWifiQuality.good);
    });

    test('firmware-shaped and malformed input', () {
      expect(HallProtocol.decodeNodeStatus({'t': 'status'}), isNull);
      expect(HallProtocol.decodeNodeStatus({'fw': ''}), isNull);
      final h = HallProtocol.decodeNodeStatus({
        'fw': ' 1.1.9 ',
        'up': -5,
        'wrssi': 31, // ESP32: not connected
        'heap': 'x',
      }, receivedAt: at)!;
      expect(h.firmware, '1.1.9');
      expect(h.uptime, Duration.zero);
      expect(h.wifiRssi, 0);
      expect(h.freeHeapKb, 0);
      expect(h.isOutdated, isTrue);
      expect(h.isLowMemory, isFalse);
    });

    test('quality, staleness and versions', () {
      NodeHealth withRssi(int r, {int heap = 100}) => NodeHealth(
        firmware: '1.2.0',
        uptime: Duration.zero,
        wifiRssi: r,
        freeHeapKb: heap,
        bleCount: 0,
        wifiCount: 0,
        receivedAt: at,
      );
      expect(withRssi(-65).wifiQuality, NodeWifiQuality.good);
      expect(withRssi(-70).wifiQuality, NodeWifiQuality.fair);
      expect(withRssi(-76).wifiQuality, NodeWifiQuality.weak);
      expect(withRssi(-60, heap: 20).isLowMemory, isTrue);
      expect(
        withRssi(-60).isStale(at.add(const Duration(seconds: 30))),
        isFalse,
      );
      expect(
        withRssi(-60).isStale(at.add(const Duration(seconds: 40))),
        isTrue,
      );
      expect(NodeHealth.compareVersions('1.10.0', '1.9.2'), 1);
      expect(NodeHealth.compareVersions('1.2', '1.2.0'), 0);
      expect(NodeHealth.compareVersions('1.1.0', '1.2.0'), -1);
    });

    test('identify carries its target', () {
      final m = HallProtocol.encodeIdentify('N-7');
      expect(HallProtocol.typeOf(m), HallProtocol.identify);
      expect(HallProtocol.identifyTargetOf(m), 'N-7');
      expect(HallProtocol.identifyTargetOf({'node': ''}), isNull);
    });
  });

  test('probes decode into phone Wi-Fi devices; junk skipped', () {
    final at = DateTime(2026, 11, 29, 10);
    final list = HallProtocol.decodeProbes({
      't': 'probes',
      'items': [
        {'id': 'da:a1:19:00:00:01', 'rssi': -58, 'n': 4, 'rnd': 1},
        {'id': '', 'rssi': -50},
        {'id': 'AA', 'rssi': 5},
        {'rssi': -50},
        'x',
      ],
    }, receivedAt: at);
    expect(list, hasLength(1));
    final d = list.single;
    expect(d.id, 'probe:DA:A1:19:00:00:01');
    expect(d.address, 'DA:A1:19:00:00:01');
    expect(d.isWifiProbe, isTrue);
    expect(d.transport, DeviceTransport.wifi);
    expect(d.deviceType, ScannedDeviceModel.wifiProbeType);
    expect(d.displayName, startsWith('Phone Wi-Fi signal'));
    expect(HallProtocol.decodeProbes({'t': 'probes'}), isEmpty);
  });
}
