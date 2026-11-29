import 'package:meta/meta.dart';

import 'package:exam_guard/features/scanner/model/new_device_alert.dart';
import 'package:exam_guard/features/scanner/model/scanned_device_model.dart';

/// This phone's part in a shared hall.
enum HallRole { none, host, member }

/// Link state shown to the invigilator. Anything but [hosting] /
/// [connected] means hall data is NOT live.
enum HallLinkStatus {
  idle,
  starting,
  hosting,
  connecting,
  connected,
  reconnecting,
  failed;

  bool get isLive => this == hosting || this == connected;
}

/// What a hall member is.
enum HallMemberKind {
  phone,

  /// Fixed Pahara ESP32 sensor node.
  node;

  static HallMemberKind parse(Object? value) =>
      value == 'node' ? HallMemberKind.node : HallMemberKind.phone;
}

/// A phone or node in the hall.
@immutable
class HallMember {
  const HallMember({
    required this.id,
    required this.name,
    required this.kind,
    this.isHost = false,
  });

  final String id;
  final String name;
  final HallMemberKind kind;
  final bool isHost;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    'host': isHost,
  };

  static HallMember? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    if (id is! String || id.isEmpty) return null;
    return HallMember(
      id: id,
      name: name is String && name.trim().isNotEmpty ? name.trim() : id,
      kind: HallMemberKind.parse(json['kind']),
      isHost: json['host'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HallMember &&
      other.id == id &&
      other.name == name &&
      other.kind == kind &&
      other.isHost == isHost;

  @override
  int get hashCode => Object.hash(id, name, kind, isHost);
}

/// A device another member of the hall currently hears.
@immutable
class RemoteDevice {
  const RemoteDevice({
    required this.device,
    required this.sourceId,
    required this.sourceName,
    required this.receivedAt,
  });

  /// As the source sees it (its RSSI, so the distance is from the source).
  final ScannedDeviceModel device;
  final String sourceId;
  final String sourceName;
  final DateTime receivedAt;

  /// Unique per source: the same device heard by two members is two rows.
  String get key => '$sourceId|${device.id}';
}

/// A new-device alert raised by another member.
@immutable
class RemoteAlert {
  const RemoteAlert({
    required this.alert,
    required this.sourceId,
    required this.sourceName,
  });

  final NewDeviceAlert alert;
  final String sourceId;
  final String sourceName;

  String get key => '$sourceId|${alert.deviceId}';

  RemoteAlert acknowledged() => RemoteAlert(
    alert: alert.copyWith(acknowledged: true),
    sourceId: sourceId,
    sourceName: sourceName,
  );
}

/// A sensor node that was in the hall and has gone (switched off,
/// unplugged, out of Wi-Fi, or tampered with).
@immutable
class OfflineNode {
  const OfflineNode({required this.member, required this.since});

  final HallMember member;
  final DateTime since;
}

/// How well a node reaches the hotspot / router.
enum NodeWifiQuality { good, fair, weak }

/// A sensor node's own report about itself (firmware 1.2.0+), sent every
/// [NodeHealth.reportEvery].
@immutable
class NodeHealth {
  const NodeHealth({
    required this.firmware,
    required this.uptime,
    required this.wifiRssi,
    required this.freeHeapKb,
    required this.bleCount,
    required this.wifiCount,
    this.probeCount = 0,
    required this.receivedAt,
  });

  /// Firmware in firmware/esp32 — bump together with `kFirmwareVersion`.
  static const String latestFirmware = '1.3.0';
  static const Duration reportEvery = Duration(seconds: 10);

  /// Three missed reports: the numbers no longer describe the node.
  static const Duration staleAfter = Duration(seconds: 35);

  /// Below this the WebSocket starts dropping batches.
  static const int weakRssi = -75;
  static const int fairRssi = -65;

  /// Below this the node may restart on its own.
  static const int lowHeapKb = 30;

  final String firmware;
  final Duration uptime;

  /// Signal of the Wi-Fi the node is joined to (dBm, 0 = unknown).
  final int wifiRssi;
  final int freeHeapKb;

  /// Devices the node heard in the last 15 s.
  final int bleCount;
  final int wifiCount;

  /// Phone Wi-Fi probe sources heard in the last 15 s (firmware 1.3.0+).
  /// Phones use random addresses, so this is activity, not a phone count.
  final int probeCount;
  final DateTime receivedAt;

  NodeWifiQuality get wifiQuality => wifiRssi >= fairRssi
      ? NodeWifiQuality.good
      : wifiRssi >= weakRssi
      ? NodeWifiQuality.fair
      : NodeWifiQuality.weak;

  bool get isLowMemory => freeHeapKb > 0 && freeHeapKb < lowHeapKb;

  bool isStale(DateTime now) => now.difference(receivedAt) > staleAfter;

  /// True when [firmware] is older than [latestFirmware].
  bool get isOutdated => compareVersions(firmware, latestFirmware) < 0;

  /// Compares dotted versions numerically ("1.10.0" > "1.9.2").
  static int compareVersions(String a, String b) {
    List<int> parts(String v) => [
      for (final p in v.trim().split('.')) int.tryParse(p) ?? 0,
    ];
    final x = parts(a);
    final y = parts(b);
    for (var i = 0; i < 3; i++) {
      final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
      if (d != 0) return d.sign;
    }
    return 0;
  }

  @override
  bool operator ==(Object other) =>
      other is NodeHealth &&
      other.firmware == firmware &&
      other.uptime == uptime &&
      other.wifiRssi == wifiRssi &&
      other.freeHeapKb == freeHeapKb &&
      other.bleCount == bleCount &&
      other.wifiCount == wifiCount &&
      other.probeCount == probeCount &&
      other.receivedAt == receivedAt;

  @override
  int get hashCode => Object.hash(
    firmware,
    uptime,
    wifiRssi,
    freeHeapKb,
    bleCount,
    wifiCount,
    probeCount,
    receivedAt,
  );
}

/// What the host's QR code carries: where to connect and the join token.
@immutable
class HallInvite {
  const HallInvite({
    required this.host,
    required this.port,
    required this.token,
    required this.room,
  });

  static const String scheme = 'pahara';

  /// Codes made before the rename still join.
  static const String _legacyScheme = 'examguard';

  final String host;
  final int port;
  final String token;
  final String room;

  Uri get socketUri => Uri(scheme: 'ws', host: host, port: port);

  /// `pahara://join?h=192.168.43.1&p=47800&t=TOKEN&r=ROOM`
  String encode() => Uri(
    scheme: scheme,
    host: 'join',
    queryParameters: {'h': host, 'p': '$port', 't': token, 'r': room},
  ).toString();

  /// Null for anything that isn't an Pahara hall invite.
  static HallInvite? parse(String text) {
    final uri = Uri.tryParse(text.trim());
    if (uri == null ||
        (uri.scheme != scheme && uri.scheme != _legacyScheme) ||
        uri.host != 'join') {
      return null;
    }
    final q = uri.queryParameters;
    final host = q['h'] ?? '';
    final port = int.tryParse(q['p'] ?? '');
    final token = q['t'] ?? '';
    if (host.isEmpty || port == null || port <= 0 || token.isEmpty) {
      return null;
    }
    return HallInvite(host: host, port: port, token: token, room: q['r'] ?? '');
  }
}
