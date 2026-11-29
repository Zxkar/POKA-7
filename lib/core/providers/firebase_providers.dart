import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ap_data.dart';
import '../models/audit_log_entry.dart';
import '../models/ble_status.dart';
import '../models/heartbeat.dart';
import '../models/ir_code.dart';
import '../models/node_status.dart';
import '../models/probe_data.dart';
import '../models/rf_status.dart';
import '../models/rfid_payload.dart';
import '../models/sc1_result.dart';
import '../services/firestore_service.dart';
import '../services/rtdb_service.dart';
import 'auth_provider.dart';

// Firebase SDK instances
final firebaseDatabaseProvider = Provider<FirebaseDatabase>((ref) {
  return FirebaseDatabase.instance;
});

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final authProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

// Services
final rtdbServiceProvider = Provider<RTDBService>((ref) {
  return RTDBService(ref.watch(firebaseDatabaseProvider));
});

final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService(ref.watch(firestoreProvider));
});

// Auth stream alias (PRD compatibility)
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges();
});

/// Gates every Firebase RTDB/Firestore stream behind [verifiedAuthUserProvider]
/// so subscriptions NEVER open before Firebase Auth token verification finishes.
Stream<T> _authGatedStream<T>(
  Ref ref,
  Stream<T> Function() streamBuilder,
) async* {
  final user = await ref.watch(verifiedAuthUserProvider.future);
  if (user == null) return;
  yield* streamBuilder();
}

/// 1-second periodic ticker for real-time node freshness, heartbeat timeout,
/// and live elapsed timers.
final clockTickProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now());
});

// Node telemetry providers (all auth-token gated)
final masterTelemetryProvider = StreamProvider<NodeStatus>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchNodeTelemetry('master'),
  );
});

final nodeATelemetryProvider = StreamProvider<NodeStatus>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchNodeTelemetry('node_a'),
  );
});

final nodeBTelemetryProvider = StreamProvider<NodeStatus>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchNodeTelemetry('node_b'),
  );
});

// Wi-Fi monitoring providers
final wifiModeLockProvider = StreamProvider<WiFiModeLock>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchWiFiModeLock(),
  );
});

final apScanProvider = StreamProvider<Map<String, APData>>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchAPScan(),
  );
});

final probeScanProvider = StreamProvider<List<ProbeData>>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchProbeScan(),
  );
});

final beaconFloodProvider = StreamProvider<BeaconFloodStatus>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchBeaconFlood(),
  );
});

final deauthStatusProvider = StreamProvider<DeauthStatus>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchDeauth(),
  );
});

final evilTwinStatusProvider = StreamProvider<EvilTwinStatus>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchEvilTwin(),
  );
});

// BLE monitoring provider
final bleStatusProvider = StreamProvider<BLEStatus>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchBLEStatus(),
  );
});

// RF monitoring provider
final rfStatusProvider = StreamProvider<RFStatus>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchRFStatus(),
  );
});

// IR monitoring + Firestore library providers
final irStatusProvider = StreamProvider<IRStatus>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchIRStatus(),
  );
});

final irLibraryProvider = StreamProvider<List<IRCode>>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(firestoreServiceProvider).watchIRLibrary(),
  );
});

// RFID monitoring + Victim Heartbeat providers
final rfidFuzzerProvider = StreamProvider<RFIDPayload>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchRFIDFuzzer(),
  );
});

final victimHeartbeatProvider = StreamProvider<Heartbeat>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(rtdbServiceProvider).watchVictimHeartbeat(),
  );
});

/// Computed provider: true when Victim Reader heartbeat elapsed > 3000ms
/// against real wall-clock Unix timestamp (updated every second).
final heartbeatTimeoutProvider = Provider<bool>((ref) {
  final now = ref.watch(clockTickProvider).valueOrNull ?? DateTime.now();
  final heartbeatAsync = ref.watch(victimHeartbeatProvider);
  return heartbeatAsync.when(
    data: (hb) {
      if (hb.tsLastHeartbeat <= 0) return false;
      final nowMs = now.millisecondsSinceEpoch;
      return (nowMs - hb.tsLastHeartbeat) > 3000;
    },
    loading: () => false,
    error: (_, _) => false,
  );
});

// Firestore latest SC1 document provider
final latestSC1DocumentProvider = StreamProvider<SC1ResultDocument?>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(firestoreServiceProvider).watchLatestSC1Result(),
  );
});

// Audit Log (read-only Firestore stream)
final auditLogProvider = StreamProvider<List<AuditLogEntry>>((ref) {
  return _authGatedStream(
    ref,
    () => ref.watch(firestoreServiceProvider).watchAuditLog(),
  );
});

/// Forces an ID token refresh and re-subscribes ALL RTDB & Firestore streams
/// simultaneously so RETRY fixes Master, Node-A, Node-B, Battery/Vector, and
/// every monitoring stream in one action.
Future<void> retryAllTelemetryStreams(WidgetRef ref) async {
  final user = ref.read(authProvider).currentUser;
  if (user != null) {
    try {
      await user.getIdToken(true);
    } catch (_) {
      // Proceed to invalidate providers so stream error states reflect latest status.
    }
  }
  ref.invalidate(verifiedAuthUserProvider);
  ref.invalidate(masterTelemetryProvider);
  ref.invalidate(nodeATelemetryProvider);
  ref.invalidate(nodeBTelemetryProvider);
  ref.invalidate(wifiModeLockProvider);
  ref.invalidate(apScanProvider);
  ref.invalidate(probeScanProvider);
  ref.invalidate(beaconFloodProvider);
  ref.invalidate(deauthStatusProvider);
  ref.invalidate(evilTwinStatusProvider);
  ref.invalidate(bleStatusProvider);
  ref.invalidate(rfStatusProvider);
  ref.invalidate(irStatusProvider);
  ref.invalidate(irLibraryProvider);
  ref.invalidate(rfidFuzzerProvider);
  ref.invalidate(victimHeartbeatProvider);
  ref.invalidate(latestSC1DocumentProvider);
  ref.invalidate(auditLogProvider);
}
