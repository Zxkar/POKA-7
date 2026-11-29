import '../../../core/models/sc1_result.dart';

export '../../../core/models/sc1_result.dart' show SC1APResult, SC1ResultDocument;

/// Input model per Access Point within a 5-minute observation batch.
class APBatchRecord {
  final String bssid;
  final String ssid;
  final int channel;
  final String securityType;
  final String pmfStatus;
  final double rssiAvg;
  final int tsFirstSeen;
  final List<bool> presenceIntervals; // exactly 5 booleans, interval 0..4

  const APBatchRecord({
    required this.bssid,
    required this.ssid,
    required this.channel,
    required this.securityType,
    required this.pmfStatus,
    required this.rssiAvg,
    required this.tsFirstSeen,
    required this.presenceIntervals,
  }) : assert(presenceIntervals.length == 5);

  APBatchRecord copyWith({
    String? ssid,
    int? channel,
    String? securityType,
    String? pmfStatus,
    double? rssiAvg,
    List<bool>? presenceIntervals,
  }) =>
      APBatchRecord(
        bssid: bssid,
        ssid: ssid ?? this.ssid,
        channel: channel ?? this.channel,
        securityType: securityType ?? this.securityType,
        pmfStatus: pmfStatus ?? this.pmfStatus,
        rssiAvg: rssiAvg ?? this.rssiAvg,
        tsFirstSeen: tsFirstSeen,
        presenceIntervals: presenceIntervals ?? this.presenceIntervals,
      );

  APBatchRecord copyWithIntervals(List<bool> intervals) =>
      copyWith(presenceIntervals: intervals);
}

class SC1BatchOutput {
  final List<SC1APResult> ranked;
  final List<SC1APResult> top3;
  final int batchApCount;
  final bool insufficient;

  const SC1BatchOutput({
    required this.ranked,
    required this.top3,
    required this.batchApCount,
    required this.insufficient,
  });
}

/// SC1 Rule-Based Scoring Engine (local analysis on Flutter).
///
/// Rules:
/// - R001: RSSI (max 30)
/// - R002: Presence consistency across five 60-second intervals (max 20)
/// - R003: Security type (max 25)
/// - R004: PMF flag (max 10)
/// Normalization: round((raw / 85) * 100)
class SC1Engine {
  SC1Engine._();

  static const int maxRaw = 85;
  static const int minAPCount = 10;

  /// R001 — RSSI (max 30)
  static int scoreR001(double rssiAvg) {
    if (rssiAvg >= -50) return 30;
    if (rssiAvg >= -65) return 20;
    if (rssiAvg >= -75) return 10;
    return 0;
  }

  /// R002 — Presence Consistency (max 20)
  /// Returns null if AP is not eligible (0 of 5 intervals observed).
  static int? scoreR002(List<bool> intervals) {
    final count = intervals.where((v) => v).length;
    if (count == 0) return null;
    if (count == 5) return 20;
    if (count >= 3) return 10;
    return 5;
  }

  /// R003 — Security Type (max 25)
  static int scoreR003(String securityType) {
    switch (securityType.toUpperCase()) {
      case 'OPEN':
        return 25;
      case 'WEP':
        return 20;
      case 'WPA':
        return 15;
      case 'WPA2':
        return 5;
      case 'WPA3':
        return 0;
      default:
        return 0;
    }
  }

  /// R004 — PMF Flag (max 10)
  static int scoreR004(String pmfStatus) {
    switch (pmfStatus.toUpperCase()) {
      case 'NOT_DETECTED':
        return 10;
      case 'PMF_CAPABLE':
        return 5;
      case 'PMF_REQUIRED':
        return 0;
      default:
        return 10;
    }
  }

  static String categorize(double finalScore) {
    if (finalScore >= 65) return 'HIGH';
    if (finalScore >= 35) return 'MEDIUM';
    return 'LOW';
  }

  /// Run SC1 analysis on a closed 5-minute batch.
  static SC1BatchOutput analyze(
    List<APBatchRecord> batch,
    Map<String, APBatchRecord> batchMap,
  ) {
    if (batch.length < minAPCount) {
      return SC1BatchOutput(
        ranked: const [],
        top3: const [],
        batchApCount: batch.length,
        insufficient: true,
      );
    }

    final eligible = <SC1APResult>[];

    for (final ap in batch) {
      final r002 = scoreR002(ap.presenceIntervals);
      if (r002 == null) continue; // 0 intervals — excluded from scoring

      final r001 = scoreR001(ap.rssiAvg);
      final r003 = scoreR003(ap.securityType);
      final r004 = scoreR004(ap.pmfStatus);
      final raw = r001 + r002 + r003 + r004;
      final finalScore = (raw / maxRaw * 100).roundToDouble();

      eligible.add(
        SC1APResult(
          bssid: ap.bssid,
          ssid: ap.ssid,
          r001: r001,
          r002: r002,
          r003: r003,
          r004: r004,
          rawScore: raw,
          finalScore: finalScore,
          category: categorize(finalScore),
          rank: 0,
        ),
      );
    }

    // Tie-breaking: finalScore DESC -> rssiAvg DESC -> tsFirstSeen ASC
    eligible.sort((a, b) {
      if (b.finalScore != a.finalScore) {
        return b.finalScore.compareTo(a.finalScore);
      }
      final rssiA = batchMap[a.bssid]?.rssiAvg ?? -100.0;
      final rssiB = batchMap[b.bssid]?.rssiAvg ?? -100.0;
      if (rssiB != rssiA) {
        return rssiB.compareTo(rssiA);
      }
      final tsA = batchMap[a.bssid]?.tsFirstSeen ?? 0;
      final tsB = batchMap[b.bssid]?.tsFirstSeen ?? 0;
      return tsA.compareTo(tsB);
    });

    final ranked = eligible
        .asMap()
        .entries
        .map((e) => e.value.copyWith(rank: e.key + 1))
        .toList();

    final top3 = ranked.take(3).toList();

    return SC1BatchOutput(
      ranked: ranked,
      top3: top3,
      batchApCount: batch.length,
      insufficient: false,
    );
  }
}
