import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/rf_status.dart';
import '../../../core/providers/firebase_providers.dart';

final rfPanelStatusProvider = Provider<AsyncValue<RFStatus>>((ref) {
  return ref.watch(rfStatusProvider);
});

/// Computes live elapsed/remaining jamming seconds using the 1-second clock tick.
final rfLiveDurationSecondsProvider = Provider<int>((ref) {
  final rf = ref.watch(rfStatusProvider).valueOrNull;
  final now = ref.watch(clockTickProvider).valueOrNull ?? DateTime.now();

  if (rf == null) return 0;
  if (!rf.jammingActive) return rf.jamDurationS;
  if (rf.ts <= 0) return rf.jamDurationS;

  final elapsed = ((now.millisecondsSinceEpoch - rf.ts) / 1000).floor();
  if (elapsed < 0) return rf.jamDurationS;
  return rf.jamDurationS > 0
      ? (rf.jamDurationS - elapsed).clamp(0, rf.jamDurationS)
      : elapsed;
});
