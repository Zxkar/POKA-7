import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/session_guard.dart';
import '../shared/widgets/mascot/bat_ambient_background.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class POKA7App extends StatelessWidget {
  const POKA7App({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProviderScope(
      child: _POKA7RouterApp(),
    );
  }
}

class _POKA7RouterApp extends ConsumerStatefulWidget {
  const _POKA7RouterApp();

  @override
  ConsumerState<_POKA7RouterApp> createState() => _POKA7RouterAppState();
}

class _POKA7RouterAppState extends ConsumerState<_POKA7RouterApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final guard = ref.read(sessionGuardProvider.notifier);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      guard.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      guard.onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        ref.read(sessionGuardProvider.notifier).recordActivity();
        ref.read(batInteractionPulseProvider.notifier).state++;
      },
      child: MaterialApp.router(
        title: 'POKA - 7',
        debugShowCheckedModeBanner: false,
        theme: buildHackerTheme(),
        darkTheme: buildHackerTheme(),
        themeMode: ThemeMode.dark,
        routerConfig: router,
      ),
    );
  }
}
