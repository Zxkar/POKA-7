import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../features/sc1/providers/sc1_provider.dart';

enum BatState { idle, activeAttack, anomaly, sc1Complete, offline }

/// Reactive mascot state computed from real-time Master telemetry,
/// RFID Victim Heartbeat timeout, and SC1 batch completion events.
final batStateProvider = Provider<BatState>((ref) {
  final masterAsync = ref.watch(masterTelemetryProvider);
  final heartbeatTimeout = ref.watch(heartbeatTimeoutProvider);
  final sc1Flash = ref.watch(sc1CompletionFlashProvider);

  if (heartbeatTimeout) return BatState.anomaly;
  if (sc1Flash) return BatState.sc1Complete;

  return masterAsync.when(
    data: (master) {
      if (master.ts > 0 && !master.firebaseOk) return BatState.offline;
      switch (master.activeVector.toUpperCase()) {
        case 'IDLE':
        case 'AP_SCAN':
        case 'PROBE_SCAN':
        case 'IR_SNIFF':
          return BatState.idle;
        default:
          return BatState.activeAttack;
      }
    },
    loading: () => BatState.idle,
    error: (_, _) => BatState.offline,
  );
});
