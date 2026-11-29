import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/rfid_payload.dart';
import '../../../core/providers/firebase_providers.dart';

const List<String> kRfidPayloadTypes = [
  'LENGTH_FUZZING',
  'INVALID_ATQA_SAK',
  'MIFARE_MALFORMED',
  'SIGNAL_INTERRUPT',
];

class RFIDSessionState {
  final List<RFIDPayload> payloadLog;
  final List<RFIDAnomalyEvent> anomalies;
  final Map<String, int> anomalyCountsByType;
  final Set<String> repeatedAnomalyTypes;
  final bool lastTimeoutFlag;

  const RFIDSessionState({
    this.payloadLog = const [],
    this.anomalies = const [],
    this.anomalyCountsByType = const {},
    this.repeatedAnomalyTypes = const {},
    this.lastTimeoutFlag = false,
  });

  RFIDSessionState copyWith({
    List<RFIDPayload>? payloadLog,
    List<RFIDAnomalyEvent>? anomalies,
    Map<String, int>? anomalyCountsByType,
    Set<String>? repeatedAnomalyTypes,
    bool? lastTimeoutFlag,
  }) =>
      RFIDSessionState(
        payloadLog: payloadLog ?? this.payloadLog,
        anomalies: anomalies ?? this.anomalies,
        anomalyCountsByType: anomalyCountsByType ?? this.anomalyCountsByType,
        repeatedAnomalyTypes: repeatedAnomalyTypes ?? this.repeatedAnomalyTypes,
        lastTimeoutFlag: lastTimeoutFlag ?? this.lastTimeoutFlag,
      );
}

/// Accumulates RFID fuzzer payload logs from RTDB and automatically correlates
/// `HEARTBEAT_TIMEOUT` events from `heartbeatTimeoutProvider` into UI anomaly logs
/// and `REPEATED_ANOMALY` flags (3+ correlations per payload_type).
class RFIDSessionNotifier extends StateNotifier<RFIDSessionState> {
  static const int maxLogEntries = 200;
  RFIDPayload _latestPayload = const RFIDPayload();

  RFIDSessionNotifier() : super(const RFIDSessionState());

  void recordPayload(RFIDPayload payload) {
    _latestPayload = payload;
    if (payload.payloadSequence <= 0 && payload.payloadHex.isEmpty) return;

    // Avoid duplicate consecutive entries with identical sequence & hex
    if (state.payloadLog.isNotEmpty) {
      final first = state.payloadLog.first;
      if (first.payloadSequence == payload.payloadSequence &&
          first.payloadHex == payload.payloadHex &&
          first.payloadType == payload.payloadType) {
        return;
      }
    }

    final updated = [payload, ...state.payloadLog];
    if (updated.length > maxLogEntries) {
      updated.removeRange(maxLogEntries, updated.length);
    }
    state = state.copyWith(payloadLog: updated);
  }

  void onHeartbeatTimeoutChanged(bool isTimedOut) {
    if (isTimedOut && !state.lastTimeoutFlag) {
      final trigger = _latestPayload;
      final type = trigger.payloadType.isEmpty || trigger.payloadType == 'NONE'
          ? 'UNKNOWN'
          : trigger.payloadType;
      final event = RFIDAnomalyEvent(
        ts: DateTime.now().millisecondsSinceEpoch,
        anomalyType: 'HEARTBEAT_TIMEOUT',
        triggerPayloadSeq: trigger.payloadSequence,
        triggerPayloadHex:
            trigger.payloadHex.isEmpty ? '—' : trigger.payloadHex,
        triggerPayloadType: type,
      );

      final updatedAnomalies = [event, ...state.anomalies];
      final counts = Map<String, int>.from(state.anomalyCountsByType);
      counts[type] = (counts[type] ?? 0) + 1;

      final repeated = Set<String>.from(state.repeatedAnomalyTypes);
      if (counts[type]! >= 3) {
        repeated.add(type);
      }

      state = state.copyWith(
        anomalies: updatedAnomalies,
        anomalyCountsByType: counts,
        repeatedAnomalyTypes: repeated,
        lastTimeoutFlag: true,
      );
    } else if (!isTimedOut && state.lastTimeoutFlag) {
      state = state.copyWith(lastTimeoutFlag: false);
    }
  }
}

final rfidSessionProvider =
    StateNotifierProvider<RFIDSessionNotifier, RFIDSessionState>((ref) {
  final notifier = RFIDSessionNotifier();

  ref.listen<AsyncValue<RFIDPayload>>(rfidFuzzerProvider, (_, next) {
    next.whenData(notifier.recordPayload);
  });

  ref.listen<bool>(heartbeatTimeoutProvider, (_, isTimedOut) {
    notifier.onHeartbeatTimeoutChanged(isTimedOut);
  });

  return notifier;
});
