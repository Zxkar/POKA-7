/// Single keystroke log entry inside RTDB `/monitoring/ble/keystroke_log/{index}`.
class KeystrokeEntry {
  final int index;
  final String key;
  final int delayMs;
  final int ts;

  const KeystrokeEntry({
    required this.index,
    required this.key,
    required this.delayMs,
    required this.ts,
  });

  factory KeystrokeEntry.fromJson(Map<dynamic, dynamic> json, {int index = 0}) =>
      KeystrokeEntry(
        index: index,
        key: (json['key'] ?? '').toString(),
        delayMs: _toInt(json['delay_ms']),
        ts: _toInt(json['ts']),
      );

  Map<String, dynamic> toJson() => {
        'key': key,
        'delay_ms': delayMs,
        'ts': ts,
      };

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }
}

/// BLE HID telemetry from RTDB `/monitoring/ble`.
class BLEStatus {
  final String hidStatus; // IDLE|ADVERTISING|PAIRED|INJECTING|DONE|FAILED
  final String pairingMethod;
  final String targetOs;
  final String payloadStatus;
  final List<KeystrokeEntry> keystrokeLog;

  const BLEStatus({
    this.hidStatus = 'IDLE',
    this.pairingMethod = '—',
    this.targetOs = 'UNKNOWN',
    this.payloadStatus = 'IDLE',
    this.keystrokeLog = const [],
  });

  factory BLEStatus.fromJson(Map<dynamic, dynamic> json) {
    final entries = <KeystrokeEntry>[];
    final rawLog = json['keystroke_log'];
    if (rawLog is List) {
      for (var i = 0; i < rawLog.length; i++) {
        final item = rawLog[i];
        if (item is Map) {
          entries.add(KeystrokeEntry.fromJson(item, index: i));
        }
      }
    } else if (rawLog is Map) {
      rawLog.forEach((k, v) {
        if (v is Map) {
          final idx = int.tryParse(k.toString()) ?? entries.length;
          entries.add(KeystrokeEntry.fromJson(v, index: idx));
        }
      });
      entries.sort((a, b) => a.index.compareTo(b.index));
    }

    return BLEStatus(
      hidStatus: (json['hid_status'] ?? 'IDLE').toString().toUpperCase(),
      pairingMethod: (json['pairing_method'] ?? '—').toString(),
      targetOs: (json['target_os'] ?? 'UNKNOWN').toString().toUpperCase(),
      payloadStatus: (json['payload_status'] ?? 'IDLE').toString().toUpperCase(),
      keystrokeLog: entries,
    );
  }

  Map<String, dynamic> toJson() => {
        'hid_status': hidStatus,
        'pairing_method': pairingMethod,
        'target_os': targetOs,
        'payload_status': payloadStatus,
        'keystroke_log': keystrokeLog.map((e) => e.toJson()).toList(),
      };
}
