import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../features/sc1/logic/sc1_engine.dart';
import '../models/audit_log_entry.dart';
import '../models/ir_code.dart';

/// Cloud Firestore service for POKA-7.
///
/// Security boundaries:
/// - `ir_library`: READ ONLY
/// - `audit_logs`: READ ONLY (written exclusively by Cloud Functions)
/// - `sc1_results`: CREATE new analysis documents + READ history
class FirestoreService {
  final FirebaseFirestore _firestore;
  final Random _random = Random.secure();

  FirestoreService(this._firestore);

  /// Real-time stream of captured IR codes (`ir_library`).
  Stream<List<IRCode>> watchIRLibrary() {
    return _firestore
        .collection('ir_library')
        .orderBy('ts', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => IRCode.fromJson(doc.data(), id: doc.id))
              .toList(),
        );
  }

  /// Manual one-shot fetch for pull-to-refresh on `ir_library`.
  Future<List<IRCode>> fetchIRLibrary() async {
    final snapshot = await _firestore
        .collection('ir_library')
        .orderBy('ts', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => IRCode.fromJson(doc.data(), id: doc.id))
        .toList();
  }

  /// Real-time read-only stream of `audit_logs`.
  /// Flutter NEVER writes, updates, or deletes `audit_logs`.
  Stream<List<AuditLogEntry>> watchAuditLog() {
    return _firestore
        .collection('audit_logs')
        .orderBy('ts', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AuditLogEntry.fromJson(doc.data(), id: doc.id))
              .toList(),
        );
  }

  /// Watches the most recently stored SC1 result document in `sc1_results`.
  Stream<SC1ResultDocument?> watchLatestSC1Result() {
    return _firestore
        .collection('sc1_results')
        .orderBy('ts_analyzed', descending: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      final doc = snapshot.docs.first;
      return SC1ResultDocument.fromJson(doc.data(), docId: doc.id);
    });
  }

  /// Persists a completed SC1 analysis batch to `sc1_results` (create-only).
  Future<SC1ResultDocument> saveSC1Result(
    SC1BatchOutput output,
    DateTime batchStart, {
    DateTime? batchEnd,
  }) async {
    final end = batchEnd ?? DateTime.now();
    final batchId = _generateUuidV4();
    final document = SC1ResultDocument(
      batchId: batchId,
      batchStartTs: batchStart.millisecondsSinceEpoch,
      batchEndTs: end.millisecondsSinceEpoch,
      apCount: output.batchApCount,
      results: output.ranked,
      topRecommendations: output.top3.map((e) => e.bssid).toList(),
      tsAnalyzed: end.millisecondsSinceEpoch,
    );

    final ref = await _firestore.collection('sc1_results').add(document.toJson());
    return SC1ResultDocument(
      docId: ref.id,
      batchId: document.batchId,
      batchStartTs: document.batchStartTs,
      batchEndTs: document.batchEndTs,
      apCount: document.apCount,
      results: document.results,
      topRecommendations: document.topRecommendations,
      tsAnalyzed: document.tsAnalyzed,
    );
  }

  String _generateUuidV4() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20, 32)}';
  }
}
