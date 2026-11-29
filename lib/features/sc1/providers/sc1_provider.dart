import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/ap_data.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/services/firestore_service.dart';
import '../logic/sc1_engine.dart';

enum BatchPhase { idle, collecting, processing, results, insufficient }

class SC1BatchState {
  final BatchPhase phase;
  final DateTime? batchStart;
  final DateTime? lastAnalyzedAt;
  final int apCount;
  final int secondsRemaining;
  final SC1BatchOutput? lastResult;
  final String? errorMessage;

  const SC1BatchState({
    required this.phase,
    this.batchStart,
    this.lastAnalyzedAt,
    required this.apCount,
    required this.secondsRemaining,
    this.lastResult,
    this.errorMessage,
  });

  SC1BatchState copyWith({
    BatchPhase? phase,
    DateTime? batchStart,
    bool clearBatchStart = false,
    DateTime? lastAnalyzedAt,
    int? apCount,
    int? secondsRemaining,
    SC1BatchOutput? lastResult,
    String? errorMessage,
    bool clearError = false,
  }) =>
      SC1BatchState(
        phase: phase ?? this.phase,
        batchStart: clearBatchStart ? null : (batchStart ?? this.batchStart),
        lastAnalyzedAt: lastAnalyzedAt ?? this.lastAnalyzedAt,
        apCount: apCount ?? this.apCount,
        secondsRemaining: secondsRemaining ?? this.secondsRemaining,
        lastResult: lastResult ?? this.lastResult,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

/// Briefly pulses true when SC1 completes a batch so BatMascot flashes green once.
final sc1CompletionFlashProvider = StateProvider<bool>((ref) => false);

/// Manages the 5-minute AP Sniffer batch window, five 60-second presence intervals,
/// automatic SC1Engine execution, and throttled Firestore persistence (`sc1_results`).
class SC1BatchNotifier extends StateNotifier<SC1BatchState> {
  final FirestoreService _firestore;
  final void Function()? onAnalysisCompleted;

  final Map<String, APBatchRecord> _currentBatch = {};
  Timer? _batchTimer;
  Timer? _countdownTimer;
  DateTime? _batchStart;
  DateTime? _lastFirestoreWriteAt;

  static const Duration batchDuration = Duration(minutes: 5);
  static const Duration minWriteCooldown = Duration(seconds: 60);
  static const int totalSeconds = 300;
  static const int maxTrackedAps = 250;

  SC1BatchNotifier(
    this._firestore, {
    this.onAnalysisCompleted,
  }) : super(
          const SC1BatchState(
            phase: BatchPhase.idle,
            apCount: 0,
            secondsRemaining: totalSeconds,
          ),
        );

  void onAPBatchSnapshot(Map<String, APData> apMap) {
    if (apMap.isEmpty) return;
    for (final ap in apMap.values) {
      onAPDataReceived(ap);
    }
  }

  void onStreamError(Object error) {
    state = state.copyWith(
      errorMessage: 'RTDB AP STREAM ERROR: $error',
    );
  }

  void onAPDataReceived(APData data) {
    if (data.bssid.isEmpty) return;
    final now = DateTime.now();

    if (_batchStart == null) {
      _batchStart = now;
      _startBatchTimers();
    }

    final elapsed = now.difference(_batchStart!);
    final intervalIndex = (elapsed.inSeconds / 60).floor().clamp(0, 4);
    final bssid = data.bssid;

    if (_currentBatch.containsKey(bssid)) {
      final existing = _currentBatch[bssid]!;
      final intervals = List<bool>.from(existing.presenceIntervals);
      intervals[intervalIndex] = true;
      _currentBatch[bssid] = existing.copyWith(
        ssid: data.ssid,
        channel: data.channel,
        securityType: data.securityType,
        pmfStatus: data.pmfStatus,
        rssiAvg: data.rssiAvg,
        presenceIntervals: intervals,
      );
    } else {
      // Bound in-memory batch size to protect mobile memory & Firestore payload cap
      if (_currentBatch.length >= maxTrackedAps) return;
      final intervals = List<bool>.filled(5, false);
      intervals[intervalIndex] = true;
      _currentBatch[bssid] = APBatchRecord(
        bssid: bssid,
        ssid: data.ssid,
        channel: data.channel,
        securityType: data.securityType,
        pmfStatus: data.pmfStatus,
        rssiAvg: data.rssiAvg,
        tsFirstSeen: data.tsLastSeen > 0
            ? data.tsLastSeen
            : now.millisecondsSinceEpoch,
        presenceIntervals: intervals,
      );
    }

    final remaining = (totalSeconds - elapsed.inSeconds).clamp(0, totalSeconds);
    state = state.copyWith(
      phase: BatchPhase.collecting,
      batchStart: _batchStart,
      apCount: _currentBatch.length,
      secondsRemaining: remaining,
      clearError: true,
    );
  }

  void _startBatchTimers() {
    _batchTimer?.cancel();
    _countdownTimer?.cancel();

    _batchTimer = Timer(batchDuration, _closeBatch);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final start = _batchStart;
      if (start == null) return;
      final elapsed = DateTime.now().difference(start).inSeconds;
      final remaining = (totalSeconds - elapsed).clamp(0, totalSeconds);
      if (mounted && state.phase == BatchPhase.collecting) {
        state = state.copyWith(secondsRemaining: remaining);
      }
    });
  }

  Future<void> _closeBatch() async {
    _countdownTimer?.cancel();
    final batchStartSnapshot = _batchStart ?? DateTime.now();
    final batchMapSnapshot = Map<String, APBatchRecord>.from(_currentBatch);
    final batchListSnapshot = batchMapSnapshot.values.toList();

    _currentBatch.clear();
    _batchStart = null;

    state = state.copyWith(
      phase: BatchPhase.processing,
      secondsRemaining: 0,
      clearBatchStart: true,
    );

    final output = SC1Engine.analyze(batchListSnapshot, batchMapSnapshot);

    if (output.insufficient) {
      state = state.copyWith(
        phase: BatchPhase.insufficient,
        apCount: output.batchApCount,
        lastResult: output,
        secondsRemaining: totalSeconds,
        clearError: true,
      );
      return;
    }

    // Write-throttling guard against excessive Firestore writes
    final now = DateTime.now();
    if (_lastFirestoreWriteAt != null &&
        now.difference(_lastFirestoreWriteAt!) < minWriteCooldown) {
      state = state.copyWith(
        phase: BatchPhase.results,
        apCount: output.batchApCount,
        lastAnalyzedAt: now,
        lastResult: output,
        secondsRemaining: totalSeconds,
        clearError: true,
      );
      return;
    }

    try {
      await _firestore.saveSC1Result(output, batchStartSnapshot);
      _lastFirestoreWriteAt = now;
      state = state.copyWith(
        phase: BatchPhase.results,
        apCount: output.batchApCount,
        lastAnalyzedAt: now,
        lastResult: output,
        secondsRemaining: totalSeconds,
        clearError: true,
      );
      onAnalysisCompleted?.call();
    } catch (e) {
      state = state.copyWith(
        phase: BatchPhase.results,
        apCount: output.batchApCount,
        lastAnalyzedAt: now,
        lastResult: output,
        secondsRemaining: totalSeconds,
        errorMessage: 'GAGAL MENYIMPAN HASIL ANALISIS KE FIRESTORE: $e',
      );
    }
  }

  @override
  void dispose() {
    _batchTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }
}

final sc1BatchProvider =
    StateNotifierProvider<SC1BatchNotifier, SC1BatchState>((ref) {
  final notifier = SC1BatchNotifier(
    ref.watch(firestoreServiceProvider),
    onAnalysisCompleted: () {
      ref.read(sc1CompletionFlashProvider.notifier).state = true;
      Timer(const Duration(seconds: 2), () {
        try {
          ref.read(sc1CompletionFlashProvider.notifier).state = false;
        } catch (_) {
          // ProviderContainer already disposed.
        }
      });
    },
  );

  // Feeds exclusively from auth-gated `apScanProvider` — zero cold-start race!
  ref.listen<AsyncValue<Map<String, APData>>>(apScanProvider, (_, next) {
    next.when(
      data: notifier.onAPBatchSnapshot,
      loading: () {},
      error: (err, _) => notifier.onStreamError(err),
    );
  });

  // Trigger throttled auto-pruning when probe stream emits large batches
  ref.listen<AsyncValue<List<dynamic>>>(probeScanProvider, (_, next) {
    next.whenData((probes) {
      if (probes.length >= 90) {
        ref.read(rtdbServiceProvider).pruneStaleProbes().catchError((_) => 0);
      }
    });
  });

  return notifier;
});

/// Effective SC1 results map keyed by BSSID for WiFiPanel table overlay.
final sc1ResultsByBssidProvider = Provider<Map<String, SC1APResult>>((ref) {
  final liveBatch = ref.watch(sc1BatchProvider);
  final latestDoc = ref.watch(latestSC1DocumentProvider).valueOrNull;

  final list = (liveBatch.lastResult != null && !liveBatch.lastResult!.insufficient)
      ? liveBatch.lastResult!.ranked
      : (latestDoc?.results ?? const <SC1APResult>[]);

  return {for (final item in list) item.bssid: item};
});
