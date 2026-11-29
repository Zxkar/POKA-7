/// Probe Request telemetry entry from RTDB `/monitoring/wifi/probe_scan/{ts_key}`.
class ProbeData {
  final String macSrc;
  final String ssidLookingFor;
  final int rssi;
  final int channel;
  final int appearances60s;
  final int ts;

  const ProbeData({
    required this.macSrc,
    required this.ssidLookingFor,
    required this.rssi,
    required this.channel,
    required this.appearances60s,
    required this.ts,
  });

  factory ProbeData.fromJson(Map<dynamic, dynamic> json) => ProbeData(
        macSrc: (json['mac_src'] ?? '00:00:00:00:00:00').toString(),
        ssidLookingFor: (json['ssid_looking_for'] ?? '<BROADCAST>').toString(),
        rssi: _toInt(json['rssi'], -100),
        channel: _toInt(json['channel']),
        appearances60s: _toInt(json['appearances_60s'], 1),
        ts: _toInt(json['ts']),
      );

  Map<String, dynamic> toJson() => {
        'mac_src': macSrc,
        'ssid_looking_for': ssidLookingFor,
        'rssi': rssi,
        'channel': channel,
        'appearances_60s': appearances60s,
        'ts': ts,
      };

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }
}
