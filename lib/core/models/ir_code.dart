/// Persistent IR code captured by firmware, stored in Firestore `ir_library/{doc_id}`.
class IRCode {
  final String id;
  final String protocol;
  final String irHexCode;
  final int bits;
  final String deviceType;
  final String captureMode;
  final int ts;

  const IRCode({
    required this.id,
    required this.protocol,
    required this.irHexCode,
    required this.bits,
    required this.deviceType,
    required this.captureMode,
    required this.ts,
  });

  factory IRCode.fromJson(Map<String, dynamic> json, {String id = ''}) => IRCode(
        id: id,
        protocol: (json['protocol'] ?? 'UNKNOWN').toString(),
        irHexCode: (json['ir_hex_code'] ?? '0x00000000').toString(),
        bits: _toInt(json['bits']),
        deviceType: (json['device_type'] ?? 'UNKNOWN').toString(),
        captureMode: (json['capture_mode'] ?? 'SNIFFING').toString(),
        ts: _toInt(json['ts']),
      );

  Map<String, dynamic> toJson() => {
        'protocol': protocol,
        'ir_hex_code': irHexCode,
        'bits': bits,
        'device_type': deviceType,
        'capture_mode': captureMode,
        'ts': ts,
      };

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }
}

/// Real-time IR status from RTDB `/monitoring/ir`.
class IRStatus {
  final String captureMode; // IDLE | SNIFFING | TVBGONE
  final String replayStatus; // IDLE | REPLAYING | DONE
  final int tvbgoneIndex;
  final String tvbgoneBrand;
  final int totalCodesDb;
  final String status;
  final String lastProtocol;
  final String lastHexCode;
  final int lastBits;

  const IRStatus({
    this.captureMode = 'IDLE',
    this.replayStatus = 'IDLE',
    this.tvbgoneIndex = 0,
    this.tvbgoneBrand = '—',
    this.totalCodesDb = 0,
    this.status = 'IDLE',
    this.lastProtocol = '',
    this.lastHexCode = '',
    this.lastBits = 0,
  });

  factory IRStatus.fromJson(Map<dynamic, dynamic> json) => IRStatus(
        captureMode: (json['capture_mode'] ?? 'IDLE').toString().toUpperCase(),
        replayStatus: (json['replay_status'] ?? 'IDLE').toString().toUpperCase(),
        tvbgoneIndex: IRCode._toInt(json['tvbgone_index']),
        tvbgoneBrand: (json['tvbgone_brand'] ?? '—').toString(),
        totalCodesDb: IRCode._toInt(json['total_codes_db']),
        status: (json['status'] ?? 'IDLE').toString().toUpperCase(),
        lastProtocol: (json['ir_protocol'] ?? '').toString(),
        lastHexCode: (json['ir_hex_code'] ?? '').toString(),
        lastBits: IRCode._toInt(json['bits']),
      );

  Map<String, dynamic> toJson() => {
        'capture_mode': captureMode,
        'replay_status': replayStatus,
        'tvbgone_index': tvbgoneIndex,
        'tvbgone_brand': tvbgoneBrand,
        'total_codes_db': totalCodesDb,
        'status': status,
      };
}
