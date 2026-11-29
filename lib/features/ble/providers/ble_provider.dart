import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/ble_status.dart';
import '../../../core/providers/firebase_providers.dart';

/// Feature-level BLE monitoring provider delegating to real-time RTDB stream.
final blePanelStatusProvider = Provider<AsyncValue<BLEStatus>>((ref) {
  return ref.watch(bleStatusProvider);
});
