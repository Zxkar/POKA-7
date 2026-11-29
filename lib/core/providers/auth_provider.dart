import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';
import 'firebase_providers.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(authProvider));
});

final authStateChangesProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges();
});

/// Emits whenever the user signs in, signs out, OR their Firebase ID token is refreshed.
final idTokenChangesProvider = StreamProvider<User?>((ref) {
  return ref.watch(authProvider).idTokenChanges();
});

/// Guarantees that Firebase Auth has restored the user AND verified/refreshed
/// a valid ID token in the native SDK BEFORE any RTDB/Firestore listener subscribes.
/// Prevents cold-start `[firebase_database/permission-denied]` race conditions.
final verifiedAuthUserProvider = FutureProvider<User?>((ref) async {
  final user = await ref.watch(idTokenChangesProvider.future);
  if (user == null) return null;
  await user.getIdToken();
  return user;
});
