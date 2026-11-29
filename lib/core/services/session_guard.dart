import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../services/auth_service.dart';

/// Holds a human-readable security notice shown on LoginScreen when a session
/// is automatically terminated due to inactivity or background timeout.
final sessionNoticeProvider = StateProvider<String?>((ref) => null);

class SessionGuardState {
  final DateTime lastActivity;
  final DateTime? pausedAt;
  final Duration idleTimeout;
  final Duration backgroundTimeout;
  final int remainingSeconds;

  const SessionGuardState({
    required this.lastActivity,
    this.pausedAt,
    required this.idleTimeout,
    required this.backgroundTimeout,
    required this.remainingSeconds,
  });

  SessionGuardState copyWith({
    DateTime? lastActivity,
    DateTime? pausedAt,
    bool clearPausedAt = false,
    int? remainingSeconds,
  }) =>
      SessionGuardState(
        lastActivity: lastActivity ?? this.lastActivity,
        pausedAt: clearPausedAt ? null : (pausedAt ?? this.pausedAt),
        idleTimeout: idleTimeout,
        backgroundTimeout: backgroundTimeout,
        remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      );
}

/// Automatic session security watchdog for POKA - 7.
///
/// Enforces:
/// 1. Idle inactivity auto-logout after [defaultIdleTimeout] (15 min).
/// 2. Background grace timeout after [defaultBackgroundTimeout] (5 min) when
///    the app is minimized or left closed and later resumed.
class SessionGuardNotifier extends StateNotifier<SessionGuardState> {
  final AuthService _authService;
  final void Function(String reason) onSessionExpired;
  Timer? _watchdogTimer;

  static const Duration defaultIdleTimeout = Duration(minutes: 15);
  static const Duration defaultBackgroundTimeout = Duration(minutes: 5);

  SessionGuardNotifier(
    this._authService, {
    required this.onSessionExpired,
    Duration idleTimeout = defaultIdleTimeout,
    Duration backgroundTimeout = defaultBackgroundTimeout,
  }) : super(
          SessionGuardState(
            lastActivity: DateTime.now(),
            idleTimeout: idleTimeout,
            backgroundTimeout: backgroundTimeout,
            remainingSeconds: idleTimeout.inSeconds,
          ),
        ) {
    _watchdogTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _checkIdleTimeout(),
    );
  }

  /// Called on user touch/gesture/navigation events to keep an active session alive.
  void recordActivity({DateTime? now}) {
    if (_authService.currentUser == null) return;
    final current = now ?? DateTime.now();
    // Throttle state updates to at most once every 10 seconds to avoid overhead.
    if (current.difference(state.lastActivity).inSeconds < 10) return;
    state = state.copyWith(
      lastActivity: current,
      remainingSeconds: state.idleTimeout.inSeconds,
    );
  }

  void onAppPaused({DateTime? now}) {
    if (_authService.currentUser == null) return;
    state = state.copyWith(pausedAt: now ?? DateTime.now());
  }

  Future<void> onAppResumed({DateTime? now}) async {
    if (_authService.currentUser == null) return;
    final current = now ?? DateTime.now();
    final paused = state.pausedAt;
    if (paused != null &&
        current.difference(paused) >= state.backgroundTimeout) {
      await _expireSession(
        'SESI DIKUNCI OTOMATIS (BACKGROUND > ${state.backgroundTimeout.inMinutes} MENIT) — SILAKAN LOGIN ULANG',
      );
      return;
    }
    if (current.difference(state.lastActivity) >= state.idleTimeout) {
      await _expireSession(
        'SESI BERAKHIR KARENA TIDAK AKTIF (${state.idleTimeout.inMinutes} MENIT) — SILAKAN LOGIN ULANG',
      );
      return;
    }
    state = state.copyWith(
      clearPausedAt: true,
      lastActivity: current,
      remainingSeconds: state.idleTimeout.inSeconds,
    );
  }

  Future<void> _checkIdleTimeout({DateTime? now}) async {
    if (_authService.currentUser == null) return;
    final current = now ?? DateTime.now();
    final elapsed = current.difference(state.lastActivity);
    if (elapsed >= state.idleTimeout) {
      await _expireSession(
        'SESI BERAKHIR KARENA TIDAK AKTIF (${state.idleTimeout.inMinutes} MENIT) — SILAKAN LOGIN ULANG',
      );
    } else {
      final rem = (state.idleTimeout.inSeconds - elapsed.inSeconds)
          .clamp(0, state.idleTimeout.inSeconds);
      state = state.copyWith(remainingSeconds: rem);
    }
  }

  Future<void> lockNow() async {
    await _expireSession('SESI DIKUNCI OLEH PENELITI — SILAKAN LOGIN ULANG');
  }

  Future<void> _expireSession(String reason) async {
    state = state.copyWith(clearPausedAt: true, remainingSeconds: 0);
    onSessionExpired(reason);
    try {
      await _authService.signOut();
    } catch (_) {
      // Auth signOut error surfaced by auth stream if offline.
    }
  }

  @override
  void dispose() {
    _watchdogTimer?.cancel();
    super.dispose();
  }
}

final sessionGuardProvider =
    StateNotifierProvider<SessionGuardNotifier, SessionGuardState>((ref) {
  return SessionGuardNotifier(
    ref.watch(authServiceProvider),
    onSessionExpired: (reason) {
      ref.read(sessionNoticeProvider.notifier).state = reason;
    },
  );
});
