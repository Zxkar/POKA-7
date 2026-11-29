/// Access Point record from RTDB `/monitoring/wifi/ap_scan/{bssid_key}`.
class APData {
  final String ssid;
  final String bssid;
  final int channel;
  final String securityType;
  final String pmfStatus;
  final double rssiAvg;
  final List<String> flags;
  final int tsLastSeen;

  const APData({
    required this.ssid,
    required this.bssid,
    required this.channel,
    required this.securityType,
    required this.pmfStatus,
    required this.rssiAvg,
    required this.flags,
    required this.tsLastSeen,
  });

  factory APData.fromJson(Map<dynamic, dynamic> json, {String? keyBssid}) {
    final rawFlags = json['flags'];
    final parsedFlags = <String>[];
    if (rawFlags is List) {
      for (final item in rawFlags) {
        if (item != null) parsedFlags.add(item.toString());
      }
    } else if (rawFlags is Map) {
      for (final val in rawFlags.values) {
        if (val != null) parsedFlags.add(val.toString());
      }
    }

    final normalizedBssid = (json['bssid'] ??
            (keyBssid != null ? keyBssid.replaceAll('_', ':') : ''))
        .toString();

    return APData(
      ssid: (json['ssid'] ?? '<HIDDEN>').toString(),
      bssid: normalizedBssid,
      channel: _toInt(json['channel']),
      securityType: (json['security_type'] ?? 'UNKNOWN').toString().toUpperCase(),
      pmfStatus: (json['pmf_status'] ?? 'NOT_DETECTED').toString().toUpperCase(),
      rssiAvg: _toDouble(json['rssi_avg'] ?? json['rssi'], -100.0),
      flags: parsedFlags,
      tsLastSeen: _toInt(json['ts_last_seen'] ?? json['ts']),
    );
  }

  Map<String, dynamic> toJson() => {
        'ssid': ssid,
        'bssid': bssid,
        'channel': channel,
        'security_type': securityType,
        'pmf_status': pmfStatus,
        'rssi_avg': rssiAvg,
        'flags': flags,
        'ts_last_seen': tsLastSeen,
      };

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }

  static double _toDouble(dynamic v, [double fallback = 0.0]) {
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? fallback;
    return fallback;
  }
}

/// RTDB `/monitoring/wifi/mode_lock`.
class WiFiModeLock {
  final String status; // UNLOCKED | LOCKED
  final String targetSsid;
  final String targetBssid;
  final int targetChannel;
  final int tsLocked;

  const WiFiModeLock({
    this.status = 'UNLOCKED',
    this.targetSsid = '',
    this.targetBssid = '',
    this.targetChannel = 0,
    this.tsLocked = 0,
  });

  bool get isLocked => status.toUpperCase() == 'LOCKED';

  factory WiFiModeLock.fromJson(Map<dynamic, dynamic> json) => WiFiModeLock(
        status: (json['status'] ?? 'UNLOCKED').toString().toUpperCase(),
        targetSsid: (json['target_ssid'] ?? '').toString(),
        targetBssid: (json['target_bssid'] ?? '').toString(),
        targetChannel: APData._toInt(json['target_channel']),
        tsLocked: APData._toInt(json['ts_locked']),
      );

  Map<String, dynamic> toJson() => {
        'status': status,
        'target_ssid': targetSsid,
        'target_bssid': targetBssid,
        'target_channel': targetChannel,
        'ts_locked': tsLocked,
      };
}

/// RTDB `/monitoring/wifi/beacon_flood`.
class BeaconFloodStatus {
  final int ssidCountActive;
  final int frameRatePerS;
  final String node;
  final String status;

  const BeaconFloodStatus({
    this.ssidCountActive = 0,
    this.frameRatePerS = 0,
    this.node = '—',
    this.status = 'IDLE',
  });

  factory BeaconFloodStatus.fromJson(Map<dynamic, dynamic> json) =>
      BeaconFloodStatus(
        ssidCountActive: APData._toInt(json['ssid_count_active']),
        frameRatePerS: APData._toInt(json['frame_rate_per_s']),
        node: (json['node'] ?? '—').toString(),
        status: (json['status'] ?? 'IDLE').toString().toUpperCase(),
      );

  Map<String, dynamic> toJson() => {
        'ssid_count_active': ssidCountActive,
        'frame_rate_per_s': frameRatePerS,
        'node': node,
        'status': status,
      };
}

/// RTDB `/monitoring/wifi/deauth`.
class DeauthStatus {
  final String targetBssid;
  final String targetClient;
  final bool pmfBlocked;
  final String pmfStatus;
  final int frameRatePerS;
  final String status;

  const DeauthStatus({
    this.targetBssid = '—',
    this.targetClient = '—',
    this.pmfBlocked = false,
    this.pmfStatus = 'NOT_DETECTED',
    this.frameRatePerS = 0,
    this.status = 'IDLE',
  });

  factory DeauthStatus.fromJson(Map<dynamic, dynamic> json) => DeauthStatus(
        targetBssid: (json['target_bssid'] ?? '—').toString(),
        targetClient: (json['target_client'] ?? '—').toString(),
        pmfBlocked: json['pmf_blocked'] == true,
        pmfStatus: (json['pmf_status'] ?? 'NOT_DETECTED').toString().toUpperCase(),
        frameRatePerS: APData._toInt(json['frame_rate_per_s']),
        status: (json['status'] ?? 'IDLE').toString().toUpperCase(),
      );

  Map<String, dynamic> toJson() => {
        'target_bssid': targetBssid,
        'target_client': targetClient,
        'pmf_blocked': pmfBlocked,
        'pmf_status': pmfStatus,
        'frame_rate_per_s': frameRatePerS,
        'status': status,
      };
}

/// Single entry inside RTDB `/monitoring/wifi/evil_twin/captive_log/{ts_key}`.
class CaptiveLogEntry {
  final int ts;
  final String inputEmail;
  final bool hasPassword;
  final String userAgent;
  final String osHint;

  const CaptiveLogEntry({
    required this.ts,
    required this.inputEmail,
    required this.hasPassword,
    required this.userAgent,
    required this.osHint,
  });

  factory CaptiveLogEntry.fromJson(Map<dynamic, dynamic> json) =>
      CaptiveLogEntry(
        ts: APData._toInt(json['ts']),
        inputEmail: (json['input_email'] ?? '').toString(),
        hasPassword: (json['input_password'] ?? '').toString().isNotEmpty,
        userAgent: (json['user_agent'] ?? '').toString(),
        osHint: (json['os_hint'] ?? 'UNKNOWN').toString().toUpperCase(),
      );

  Map<String, dynamic> toJson() => {
        'ts': ts,
        'input_email': inputEmail,
        'input_password': hasPassword ? '[CAPTURED]' : '',
        'user_agent': userAgent,
        'os_hint': osHint,
      };
}

/// RTDB `/monitoring/wifi/evil_twin`.
class EvilTwinStatus {
  final String evilTwinSsid;
  final int clientsConnected;
  final String status;
  final List<CaptiveLogEntry> captiveLog;

  const EvilTwinStatus({
    this.evilTwinSsid = '—',
    this.clientsConnected = 0,
    this.status = 'IDLE',
    this.captiveLog = const [],
  });

  factory EvilTwinStatus.fromJson(Map<dynamic, dynamic> json) {
    final logs = <CaptiveLogEntry>[];
    final rawLog = json['captive_log'];
    if (rawLog is Map) {
      for (final entry in rawLog.values) {
        if (entry is Map) {
          logs.add(CaptiveLogEntry.fromJson(entry));
        }
      }
    } else if (rawLog is List) {
      for (final entry in rawLog) {
        if (entry is Map) {
          logs.add(CaptiveLogEntry.fromJson(entry));
        }
      }
    }
    logs.sort((a, b) => b.ts.compareTo(a.ts));

    return EvilTwinStatus(
      evilTwinSsid: (json['evil_twin_ssid'] ?? '—').toString(),
      clientsConnected: APData._toInt(json['clients_connected']),
      status: (json['status'] ?? 'IDLE').toString().toUpperCase(),
      captiveLog: logs,
    );
  }

  Map<String, dynamic> toJson() => {
        'evil_twin_ssid': evilTwinSsid,
        'clients_connected': clientsConnected,
        'status': status,
        'captive_log': captiveLog.map((e) => e.toJson()).toList(),
      };
}
