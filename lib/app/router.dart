import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/providers/firebase_providers.dart';
import '../features/audit_log/screens/audit_log_panel.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/ble/screens/ble_panel.dart';
import '../features/home/screens/home_screen.dart';
import '../features/ir/screens/ir_panel.dart';
import '../features/rf/screens/rf_panel.dart';
import '../features/rfid/screens/rfid_panel.dart';
import '../features/sc1/screens/sc1_panel.dart';
import '../features/wifi/screens/wifi_panel.dart';
import '../shared/widgets/poka7_scaffold.dart';

class _GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<dynamic> _subscription;

  _GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) {
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

CustomTransitionPage<void> _cyberTransitionPage(
  GoRouterState state,
  Widget child,
) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authProvider);
  final refreshListenable = _GoRouterRefreshStream(auth.authStateChanges());
  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final isLoggedIn = auth.currentUser != null;
      final isLoginRoute = state.uri.path == '/login';
      if (!isLoggedIn && !isLoginRoute) return '/login';
      if (isLoggedIn && isLoginRoute) return '/home';
      if (state.uri.path == '/audit_log') return '/audit';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) =>
            _cyberTransitionPage(state, const LoginScreen()),
      ),
      ShellRoute(
        pageBuilder: (context, state, child) =>
            _cyberTransitionPage(state, POKA7Scaffold(child: child)),
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          GoRoute(path: '/wifi', builder: (_, _) => const WiFiPanel()),
          GoRoute(path: '/ble', builder: (_, _) => const BLEPanel()),
          GoRoute(path: '/rf', builder: (_, _) => const RFPanel()),
          GoRoute(path: '/ir', builder: (_, _) => const IRPanel()),
          GoRoute(path: '/rfid', builder: (_, _) => const RFIDPanel()),
          GoRoute(path: '/sc1', builder: (_, _) => const SC1Panel()),
          GoRoute(path: '/audit', builder: (_, _) => const AuditLogPanel()),
        ],
      ),
    ],
  );
});
