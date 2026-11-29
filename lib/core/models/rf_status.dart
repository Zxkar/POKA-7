/// RF 2.4GHz Barrage Jamming telemetry from RTDB `/monitoring/rf`.
class RFStatus {
  final String rfMode;
  final int channelNrf24_1;
  final int channelNrf24_2;
  final int txPowerDbm;
  final int jamDurationS;
  final bool jammingActive;
  final String targetDescription;
  final int ts;

  const RFStatus({
    this.rfMode = 'IDLE',
    this.channelNrf24_1 = 0,
    this.channelNrf24_2 = 0,
    this.txPowerDbm = 0,
    this.jamDurationS = 0,
    this.jammingActive = false,
    this.targetDescription = '—',
    this.ts = 0,
  });

  factory RFStatus.fromJson(Map<dynamic, dynamic> json) => RFStatus(
        rfMode: (json['rf_mode'] ?? 'IDLE').toString(),
        channelNrf24_1: _toInt(json['channel_nrf24_1']),
        channelNrf24_2: _toInt(json['channel_nrf24_2']),
        txPowerDbm: _toInt(json['tx_power_dbm']),
        jamDurationS: _toInt(json['jam_duration_s']),
        jammingActive: json['jamming_active'] == true,
        targetDescription: (json['target_description'] ?? '—').toString(),
        ts: _toInt(json['ts']),
      );

  Map<String, dynamic> toJson() => {
        'rf_mode': rfMode,
        'channel_nrf24_1': channelNrf24_1,
        'channel_nrf24_2': channelNrf24_2,
        'tx_power_dbm': txPowerDbm,
        'jam_duration_s': jamDurationS,
        'jamming_active': jammingActive,
        'target_description': targetDescription,
        'ts': ts,
      };

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }
}
