/// Read-only Audit Log entry from Cloud Firestore `audit_logs/{doc_id}`.
/// Written exclusively by Cloud Functions.
class AuditLogEntry {
  final String id;
  final int ts;
  final String node;
  final String vector;
  final String eventType;
  final String target;
  final Map<String, dynamic> details;

  const AuditLogEntry({
    required this.id,
    required this.ts,
    required this.node,
    required this.vector,
    required this.eventType,
    required this.target,
    this.details = const {},
  });

  factory AuditLogEntry.fromJson(
    Map<String, dynamic> json, {
    String id = '',
  }) {
    final rawDetails = json['details'];
    final parsedDetails = rawDetails is Map
        ? Map<String, dynamic>.from(rawDetails)
        : <String, dynamic>{};

    return AuditLogEntry(
      id: id,
      ts: _toInt(json['ts']),
      node: (json['node'] ?? 'UNKNOWN').toString(),
      vector: (json['vector'] ?? 'UNKNOWN').toString(),
      eventType: (json['event_type'] ?? 'UNKNOWN').toString(),
      target: (json['target'] ?? '—').toString(),
      details: parsedDetails,
    );
  }

  Map<String, dynamic> toJson() => {
        'ts': ts,
        'node': node,
        'vector': vector,
        'event_type': eventType,
        'target': target,
        'details': details,
      };

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }
}
