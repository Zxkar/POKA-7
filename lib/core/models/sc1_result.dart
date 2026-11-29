/// Per-AP output record produced by SC1 Rule-Based Scoring and stored in Firestore.
class SC1APResult {
  final String bssid;
  final String ssid;
  final int r001;
  final int r002;
  final int r003;
  final int r004;
  final int rawScore;
  final double finalScore; // 0–100, normalized
  final String category; // "HIGH" | "MEDIUM" | "LOW"
  final int rank;

  const SC1APResult({
    required this.bssid,
    required this.ssid,
    required this.r001,
    required this.r002,
    required this.r003,
    required this.r004,
    required this.rawScore,
    required this.finalScore,
    required this.category,
    required this.rank,
  });

  SC1APResult copyWith({int? rank}) => SC1APResult(
        bssid: bssid,
        ssid: ssid,
        r001: r001,
        r002: r002,
        r003: r003,
        r004: r004,
        rawScore: rawScore,
        finalScore: finalScore,
        category: category,
        rank: rank ?? this.rank,
      );

  factory SC1APResult.fromJson(Map<String, dynamic> json) => SC1APResult(
        bssid: (json['bssid'] ?? '').toString(),
        ssid: (json['ssid'] ?? '').toString(),
        r001: _toInt(json['r001']),
        r002: _toInt(json['r002']),
        r003: _toInt(json['r003']),
        r004: _toInt(json['r004']),
        rawScore: _toInt(json['raw']),
        finalScore: _toDouble(json['final']),
        category: (json['category'] ?? 'LOW').toString().toUpperCase(),
        rank: _toInt(json['rank']),
      );

  Map<String, dynamic> toJson() => {
        'bssid': bssid,
        'ssid': ssid,
        'r001': r001,
        'r002': r002,
        'r003': r003,
        'r004': r004,
        'raw': rawScore,
        'final': finalScore,
        'category': category,
        'rank': rank,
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

/// Complete SC1 analysis document stored in Firestore `sc1_results/{doc_id}`.
class SC1ResultDocument {
  final String docId;
  final String batchId;
  final int batchStartTs;
  final int batchEndTs;
  final int apCount;
  final List<SC1APResult> results;
  final List<String> topRecommendations;
  final int tsAnalyzed;

  const SC1ResultDocument({
    this.docId = '',
    required this.batchId,
    required this.batchStartTs,
    required this.batchEndTs,
    required this.apCount,
    required this.results,
    required this.topRecommendations,
    required this.tsAnalyzed,
  });

  factory SC1ResultDocument.fromJson(
    Map<String, dynamic> json, {
    String docId = '',
  }) {
    final rawResults = json['results'];
    final parsedResults = <SC1APResult>[];
    if (rawResults is List) {
      for (final item in rawResults) {
        if (item is Map) {
          parsedResults.add(
            SC1APResult.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawTop = json['top_recommendations'];
    final parsedTop = <String>[];
    if (rawTop is List) {
      for (final item in rawTop) {
        if (item != null) parsedTop.add(item.toString());
      }
    }

    return SC1ResultDocument(
      docId: docId,
      batchId: (json['batch_id'] ?? '').toString(),
      batchStartTs: SC1APResult._toInt(json['batch_start_ts']),
      batchEndTs: SC1APResult._toInt(json['batch_end_ts']),
      apCount: SC1APResult._toInt(json['ap_count']),
      results: parsedResults,
      topRecommendations: parsedTop,
      tsAnalyzed: SC1APResult._toInt(json['ts_analyzed']),
    );
  }

  Map<String, dynamic> toJson() => {
        'batch_id': batchId,
        'batch_start_ts': batchStartTs,
        'batch_end_ts': batchEndTs,
        'ap_count': apCount,
        'results': results.map((r) => r.toJson()).toList(),
        'top_recommendations': topRecommendations,
        'ts_analyzed': tsAnalyzed,
      };
}
