/// Victim Reader heartbeat telemetry from RTDB `/monitoring/rfid/victim`.
class Heartbeat {
  final int tsLastHeartbeat;
  final int lastReceivedPayloadSeq;
  final String readerStatus; // NORMAL | TIMEOUT | ERROR

  const Heartbeat({
    this.tsLastHeartbeat = 0,
    this.lastReceivedPayloadSeq = 0,
    this.readerStatus = 'NORMAL',
  });

  factory Heartbeat.fromJson(Map<dynamic, dynamic> json) => Heartbeat(
        tsLastHeartbeat: _toInt(json['ts_last_heartbeat']),
        lastReceivedPayloadSeq: _toInt(json['last_received_payload_seq']),
        readerStatus: (json['reader_status'] ?? 'NORMAL').toString().toUpperCase(),
      );

  Map<String, dynamic> toJson() => {
        'ts_last_heartbeat': tsLastHeartbeat,
        'last_received_payload_seq': lastReceivedPayloadSeq,
        'reader_status': readerStatus,
      };

  /// Elapsed milliseconds since last heartbeat relative to [nowMs].
  int elapsedMs(int nowMs) {
    if (tsLastHeartbeat <= 0) return -1;
    final diff = nowMs - tsLastHeartbeat;
    return diff < 0 ? 0 : diff;
  }

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }
}
