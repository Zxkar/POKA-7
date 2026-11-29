/// Represents telemetry status for a POKA-7 hardware node
/// (`/telemetry/master`, `/telemetry/node_a`, `/telemetry/node_b`).
class NodeStatus {
  final String nodeId;
  final int ts;
  final int uptimeS;
  final int batteryPct;
  final bool wifiConnected;
  final bool firebaseOk;
  final String activeVector;
  final bool alive;
  final String activeTask;
  final String readerStatus;

  const NodeStatus({
    required this.nodeId,
    required this.ts,
    this.uptimeS = 0,
    this.batteryPct = 0,
    this.wifiConnected = false,
    this.firebaseOk = false,
    this.activeVector = 'IDLE',
    this.alive = false,
    this.activeTask = 'IDLE',
    this.readerStatus = 'NORMAL',
  });

  factory NodeStatus.empty(String nodeId) => NodeStatus(
        nodeId: nodeId,
        ts: 0,
      );

  factory NodeStatus.fromJson(
    Map<dynamic, dynamic> json, {
    required String nodeId,
  }) {
    final tsVal = _toInt(json['ts']);
    final isMaster = nodeId == 'master';
    final aliveRaw = json['alive'];
    final aliveVal = aliveRaw is bool
        ? aliveRaw
        : (isMaster ? tsVal > 0 : false);

    return NodeStatus(
      nodeId: nodeId,
      ts: tsVal,
      uptimeS: _toInt(json['uptime_s']),
      batteryPct: _toInt(json['battery_pct']),
      wifiConnected: json['wifi_connected'] == true,
      firebaseOk: json['firebase_ok'] == true,
      activeVector: (json['active_vector'] ?? 'IDLE').toString(),
      alive: aliveVal,
      activeTask: (json['active_task'] ?? 'IDLE').toString(),
      readerStatus: (json['reader_status'] ?? 'NORMAL').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    if (nodeId == 'master') {
      return {
        'ts': ts,
        'uptime_s': uptimeS,
        'battery_pct': batteryPct,
        'wifi_connected': wifiConnected,
        'firebase_ok': firebaseOk,
        'active_vector': activeVector,
      };
    }
    if (nodeId == 'node_a') {
      return {
        'ts': ts,
        'alive': alive,
        'active_task': activeTask,
      };
    }
    return {
      'ts': ts,
      'alive': alive,
      'reader_status': readerStatus,
    };
  }

  /// Node is considered online if timestamp is within 10 seconds of [nowMs]
  /// (and `alive` is true for secondary nodes).
  bool isOnline(int nowMs) {
    if (ts <= 0) return false;
    final fresh = (nowMs - ts).abs() < 10000;
    if (nodeId == 'master') return fresh;
    return alive && fresh;
  }

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }
}
