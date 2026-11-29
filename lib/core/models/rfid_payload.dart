/// RFID Fuzzer telemetry from RTDB `/monitoring/rfid/fuzzer`.
class RFIDPayload {
  final String fuzzerStatus; // IDLE | FUZZING
  final String payloadType; // LENGTH_FUZZING|INVALID_ATQA_SAK|MIFARE_MALFORMED|SIGNAL_INTERRUPT
  final int payloadSequence;
  final String payloadHex;
  final int payloadLength;
  final int ts;

  const RFIDPayload({
    this.fuzzerStatus = 'IDLE',
    this.payloadType = 'NONE',
    this.payloadSequence = 0,
    this.payloadHex = '',
    this.payloadLength = 0,
    this.ts = 0,
  });

  factory RFIDPayload.fromJson(Map<dynamic, dynamic> json) => RFIDPayload(
        fuzzerStatus: (json['fuzzer_status'] ?? 'IDLE').toString().toUpperCase(),
        payloadType: (json['payload_type'] ?? 'NONE').toString().toUpperCase(),
        payloadSequence: _toInt(json['payload_sequence']),
        payloadHex: (json['payload_hex'] ?? '').toString(),
        payloadLength: _toInt(json['payload_length']),
        ts: _toInt(json['ts'], DateTime.now().millisecondsSinceEpoch),
      );

  Map<String, dynamic> toJson() => {
        'fuzzer_status': fuzzerStatus,
        'payload_type': payloadType,
        'payload_sequence': payloadSequence,
        'payload_hex': payloadHex,
        'payload_length': payloadLength,
        'ts': ts,
      };

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }
}

/// Correlated anomaly event created in Flutter UI state when
/// `HEARTBEAT_TIMEOUT` occurs on Node-B Victim Reader.
class RFIDAnomalyEvent {
  final int ts;
  final String anomalyType;
  final int triggerPayloadSeq;
  final String triggerPayloadHex;
  final String triggerPayloadType;

  const RFIDAnomalyEvent({
    required this.ts,
    this.anomalyType = 'HEARTBEAT_TIMEOUT',
    required this.triggerPayloadSeq,
    required this.triggerPayloadHex,
    required this.triggerPayloadType,
  });

  Map<String, dynamic> toJson() => {
        'ts': ts,
        'anomaly_type': anomalyType,
        'trigger_payload_seq': triggerPayloadSeq,
        'trigger_payload_hex': triggerPayloadHex,
        'trigger_payload_type': triggerPayloadType,
      };
}
