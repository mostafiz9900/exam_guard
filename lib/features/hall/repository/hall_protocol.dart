import 'package:exam_guard/features/hall/model/hall_models.dart';
import 'package:exam_guard/features/scanner/repository/bluetooth_device_inspector.dart';
import 'package:exam_guard/features/scanner/repository/wireless_classifier.dart';
import 'package:exam_guard/features/scanner/model/new_device_alert.dart';
import 'package:exam_guard/features/scanner/model/scanned_device_model.dart';

/// Hall link protocol v1: JSON objects `{"t": type, "v": 1, ...}` over the
/// local link. Shared with the ESP32 node firmware (firmware/esp32) — keep
/// both in step.
abstract final class HallProtocol {
  static const int version = 1;

  static const String hello = 'hello';
  static const String welcome = 'welcome';
  static const String reject = 'reject';
  static const String sightings = 'sightings';
  static const String alert = 'alert';
  static const String members = 'members';

  /// Node → hub, every 10 s (firmware 1.2.0+): the node's own health.
  static const String nodeStatus = 'status';

  /// Node → hub, every 2 s (firmware 1.3.0+): phones' Wi-Fi probe
  /// requests. A separate type so older apps don't read them as BLE.
  static const String probes = 'probes';

  /// Phone → hub → node: blink the node's light so it can be found.
  static const String identify = 'identify';

  /// How long a node blinks for one identify request.
  static const int identifySeconds = 10;

  /// Reasons in [reject] messages.
  static const String badToken = 'bad_token';
  static const String badVersion = 'bad_version';
  static const String badHello = 'bad_hello';

  /// Sightings per batch: the strongest, enough for any exam hall.
  static const int maxSightings = 60;

  static Map<String, Object?> _msg(String type, Map<String, Object?> body) => {
    't': type,
    'v': version,
    ...body,
  };

  static String? typeOf(Map<String, Object?> json) =>
      json['t'] is String ? json['t']! as String : null;

  // ── hello / welcome / reject ──────────────────────────────────────────

  /// Phones send the invite [token]; nodes send their configured node key
  /// in the same field.
  static Map<String, Object?> encodeHello(HallMember me, String token) =>
      _msg(hello, {'token': token, 'member': me.toJson()});

  static Map<String, Object?> encodeWelcome(
    String room,
    List<HallMember> all,
  ) => _msg(welcome, {
    'room': room,
    'members': [for (final m in all) m.toJson()],
  });

  static Map<String, Object?> encodeReject(String reason) =>
      _msg(reject, {'reason': reason});

  static Map<String, Object?> encodeMembers(List<HallMember> all) =>
      _msg(members, {
        'members': [for (final m in all) m.toJson()],
      });

  static List<HallMember> decodeMembers(Map<String, Object?> json) => [
    for (final m in (json['members'] as List?) ?? const [])
      ?HallMember.fromJson(m),
  ];

  // ── sightings ─────────────────────────────────────────────────────────

  static Map<String, Object?> encodeSightings(
    String from,
    List<ScannedDeviceModel> devices,
  ) => _msg(sightings, {
    'from': from,
    'items': [
      for (final d in devices)
        {
          'id': d.id,
          'name': d.hasName ? d.displayName : '',
          'type': d.deviceType,
          'mfr': d.manufacturer,
          'rssi': d.rssi,
          'tx': d.transport.name,
          'at': d.lastSeen.millisecondsSinceEpoch,
          if (d.txPower != null) 'txp': d.txPower,
        },
    ],
  });

  /// Phones send classified devices. ESP32 nodes send raw clues instead —
  /// `mfid` (company id), `mfb` (first manufacturer byte), `svc` (service
  /// UUIDs) for BLE, the SSID/BSSID for Wi-Fi — and are classified here with
  /// the phones' own rules, so a node's category means the same thing.
  static List<ScannedDeviceModel> decodeSightings(Map<String, Object?> json) {
    final items = (json['items'] as List?) ?? const [];
    final bssids = [
      for (final i in items)
        if (i is Map && i['tx'] == 'wifi' && i['id'] is String)
          (i['id']! as String).replaceFirst(
            ScannedDeviceModel.wifiIdPrefix,
            '',
          ),
    ];
    final out = <ScannedDeviceModel>[];
    for (final item in items) {
      final d = _device(item);
      if (d == null) continue;
      out.add(
        item is Map && item['type'] == null ? _classify(d, item, bssids) : d,
      );
    }
    return out;
  }

  static ScannedDeviceModel _classify(
    ScannedDeviceModel d,
    Map<Object?, Object?> raw,
    List<String> bssids,
  ) {
    if (d.transport == DeviceTransport.wifi) {
      final bssid = d.id.replaceFirst(ScannedDeviceModel.wifiIdPrefix, '');
      return d.copyWith(
        manufacturer: ScannedDeviceModel.wifiManufacturer,
        deviceType: WirelessClassifier.wifiDeviceType(
          d.name,
          bssid,
          scanBssids: bssids,
        ),
      );
    }
    final mfid = raw['mfid'];
    final mfb = raw['mfb'];
    final data = <int, List<int>>{
      if (mfid is num) mfid.toInt(): [if (mfb is num) mfb.toInt()],
    };
    final services = [
      for (final u in (raw['svc'] as List?) ?? const [])
        if (u is String) u.toUpperCase(),
    ];
    final manufacturer = BluetoothDeviceInspector.resolveManufacturer(
      d.id,
      data,
    );
    return d.copyWith(
      manufacturer: manufacturer,
      serviceUuids: services,
      deviceType: BluetoothDeviceInspector.resolveDeviceType(
        d.name,
        manufacturer,
        services,
        data,
      ),
    );
  }

  static ScannedDeviceModel? _device(Object? item) {
    if (item is! Map) return null;
    final id = item['id'];
    final rssi = item['rssi'];
    if (id is! String || id.isEmpty || rssi is! num) return null;
    final at = item['at'];
    final seen = at is num
        ? DateTime.fromMillisecondsSinceEpoch(at.toInt())
        : DateTime.now();
    final txp = item['txp'];
    return ScannedDeviceModel(
      id: id,
      name: item['name'] is String ? item['name']! as String : '',
      manufacturer: item['mfr'] is String && (item['mfr']! as String).isNotEmpty
          ? item['mfr']! as String
          : 'Generic BLE Hardware',
      deviceType: item['type'] is String && (item['type']! as String).isNotEmpty
          ? item['type']! as String
          : 'BLE Broadcast Beacon',
      rssi: rssi.toInt(),
      txPower: txp is num ? txp.toInt() : null,
      isConnectable: false,
      lastSeen: seen,
      firstSeen: seen,
      transport: _transport(item['tx']),
    );
  }

  static DeviceTransport _transport(Object? value) => switch (value) {
    'classic' => DeviceTransport.classic,
    'wifi' => DeviceTransport.wifi,
    _ => DeviceTransport.ble,
  };

  // ── alerts ────────────────────────────────────────────────────────────

  static Map<String, Object?> encodeAlert(String from, NewDeviceAlert a) =>
      _msg(alert, {
        'from': from,
        'alert': {
          'id': a.deviceId,
          'name': a.displayName,
          'type': a.deviceType,
          'tx': a.transport.name,
          'rssi': a.rssi,
          'at': a.detectedAt.millisecondsSinceEpoch,
        },
      });

  static NewDeviceAlert? decodeAlert(Map<String, Object?> json) {
    final a = json['alert'];
    if (a is! Map) return null;
    final id = a['id'];
    final rssi = a['rssi'];
    final at = a['at'];
    if (id is! String || id.isEmpty || rssi is! num || at is! num) return null;
    return NewDeviceAlert(
      deviceId: id,
      displayName: a['name'] is String ? a['name']! as String : id,
      deviceType: a['type'] is String ? a['type']! as String : '',
      transport: _transport(a['tx']),
      rssi: rssi.toInt(),
      detectedAt: DateTime.fromMillisecondsSinceEpoch(at.toInt()),
    );
  }

  // ── node status / identify ────────────────────────────────────────────

  /// What firmware sends; used by tests and the fake node tool.
  static Map<String, Object?> encodeNodeStatus(String from, NodeHealth h) =>
      _msg(nodeStatus, {
        'from': from,
        'fw': h.firmware,
        'up': h.uptime.inSeconds,
        'wrssi': h.wifiRssi,
        'heap': h.freeHeapKb,
        'ble': h.bleCount,
        'wifi': h.wifiCount,
        'probe': h.probeCount,
      });

  /// Null without a firmware version; missing numbers read as 0.
  static NodeHealth? decodeNodeStatus(
    Map<String, Object?> json, {
    DateTime? receivedAt,
  }) {
    final fw = json['fw'];
    if (fw is! String || fw.trim().isEmpty) return null;
    int number(String key) {
      final v = json[key];
      return v is num ? v.toInt() : 0;
    }

    final rssi = number('wrssi');
    return NodeHealth(
      firmware: fw.trim(),
      uptime: Duration(seconds: number('up').clamp(0, 1 << 31)),
      // Positive values are the ESP32's "not connected" marker.
      wifiRssi: rssi < 0 ? rssi : 0,
      freeHeapKb: number('heap').clamp(0, 1 << 20),
      bleCount: number('ble').clamp(0, 10000),
      wifiCount: number('wifi').clamp(0, 10000),
      probeCount: number('probe').clamp(0, 10000),
      receivedAt: receivedAt ?? DateTime.now(),
    );
  }

  /// Firmware shape: `{"t":"probes","items":[{"id":MAC,"rssi":-60,"n":3,
  /// "rnd":1}]}`. Each becomes a Wi-Fi "device" with a `probe:` id.
  static List<ScannedDeviceModel> decodeProbes(
    Map<String, Object?> json, {
    DateTime? receivedAt,
  }) {
    final now = receivedAt ?? DateTime.now();
    return [
      for (final item in (json['items'] as List?) ?? const [])
        if (item is Map &&
            item['id'] is String &&
            (item['id']! as String).isNotEmpty &&
            item['rssi'] is num &&
            (item['rssi']! as num) < 0)
          ScannedDeviceModel(
            id:
                '${ScannedDeviceModel.probeIdPrefix}'
                '${(item['id']! as String).toUpperCase()}',
            name: '',
            manufacturer: ScannedDeviceModel.wifiManufacturer,
            deviceType: ScannedDeviceModel.wifiProbeType,
            rssi: (item['rssi']! as num).toInt(),
            isConnectable: false,
            lastSeen: now,
            firstSeen: now,
            transport: DeviceTransport.wifi,
          ),
    ];
  }

  /// Test / fake-node helper: the firmware's `probes` message.
  static Map<String, Object?> encodeProbes(
    String from,
    List<({String mac, int rssi})> items,
  ) => _msg(probes, {
    'from': from,
    'items': [
      for (final i in items) {'id': i.mac, 'rssi': i.rssi, 'n': 1},
    ],
  });

  /// [node] names the target when a member phone asks the host to forward.
  static Map<String, Object?> encodeIdentify(
    String node, {
    int seconds = identifySeconds,
  }) => _msg(identify, {'node': node, 'secs': seconds});

  static String? identifyTargetOf(Map<String, Object?> json) =>
      json['node'] is String && (json['node']! as String).isNotEmpty
      ? json['node']! as String
      : null;

  static String? fromOf(Map<String, Object?> json) =>
      json['from'] is String ? json['from']! as String : null;
}
