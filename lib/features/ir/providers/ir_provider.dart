import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/ir_code.dart';
import '../../../core/providers/firebase_providers.dart';

final irPanelStatusProvider = Provider<AsyncValue<IRStatus>>((ref) {
  return ref.watch(irStatusProvider);
});

final irLibraryListProvider = Provider<AsyncValue<List<IRCode>>>((ref) {
  return ref.watch(irLibraryProvider);
});
