import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/models/node_status.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/firebase_providers.dart';
import '../../core/services/session_guard.dart';
import '../../features/audit_log/providers/audit_log_provider.dart';
import '../../features/audit_log/screens/audit_log_panel.dart';
import '../../features/ble/screens/ble_panel.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/ir/screens/ir_panel.dart';
import '../../features/rf/screens/rf_panel.dart';
import '../../features/rfid/providers/rfid_provider.dart';
import '../../features/rfid/screens/rfid_panel.dart';
import '../../features/sc1/providers/sc1_provider.dart';
import '../../features/sc1/screens/sc1_panel.dart';
import '../../features/wifi/screens/wifi_panel.dart';
import 'mascot/bat_ambient_background.dart';
import 'mascot/bat_flight_transition.dart';
import 'mascot/bat_mascot.dart';

class DeckDestination {
  final String route;
  final String shortLabel;
  final String headerTitle;
  final IconData icon;
  final Widget page;

  const DeckDestination({
    required this.route,
    required this.shortLabel,
    required this.headerTitle,
    required this.icon,
    required this.page,
  });
}

const List<DeckDestination> kDeckDestinations = [
  DeckDestination(
    route: '/home',
    shortLabel: 'HOME',
    headerTitle: 'POKA - 7 DECK',
    icon: Icons.terminal_rounded,
    page: HomeScreen(),
  ),
  DeckDestination(
    route: '/wifi',
    shortLabel: 'WI-FI',
    headerTitle: 'WI-FI 802.11',
    icon: Icons.wifi_rounded,
    page: WiFiPanel(),
  ),
  DeckDestination(
    route: '/ble',
    shortLabel: 'BLE',
    headerTitle: 'BLE 5.0 HID',
    icon: Icons.bluetooth_rounded,
    page: BLEPanel(),
  ),
  DeckDestination(
    route: '/rf',
    shortLabel: 'RF 2.4G',
    headerTitle: 'RF 2.4GHz JAMMER',
    icon: Icons.cell_tower_rounded,
    page: RFPanel(),
  ),
  DeckDestination(
    route: '/ir',
    shortLabel: 'INFRARED',
    headerTitle: 'INFRARED SUITE',
    icon: Icons.sensors_rounded,
    page: IRPanel(),
  ),
  DeckDestination(
    route: '/rfid',
    shortLabel: 'RFID',
    headerTitle: 'RFID 13.56MHz',
    icon: Icons.credit_card_rounded,
    page: RFIDPanel(),
  ),
  DeckDestination(
    route: '/sc1',
    shortLabel: 'HEURISTICS',
    headerTitle: 'THREAT HEURISTICS ENGINE',
    icon: Icons.auto_graph_rounded,
    page: SC1Panel(),
  ),
  DeckDestination(
    route: '/audit',
    shortLabel: 'AUDIT LOG',
    headerTitle: 'AUDIT LOG',
    icon: Icons.list_alt_rounded,
    page: AuditLogPanel(),
  ),
];

/// Tactile swipeable hardware-style ShellRoute deck replacing the standard Drawer.
///
/// Supports horizontal left/right gesture swiping across all 8 POKA - 7 panels,
/// synchronized with GoRouter paths and an interactive glowing neon module carousel,
/// backed by [BatAmbientBackground] and [BatFlightTransitionOverlay].
class POKA7Scaffold extends ConsumerStatefulWidget {
  final Widget child;

  const POKA7Scaffold({
    super.key,
    required this.child,
  });

  @override
  ConsumerState<POKA7Scaffold> createState() => _POKA7ScaffoldState();
}

class _POKA7ScaffoldState extends ConsumerState<POKA7Scaffold> {
  late final PageController _pageController;
  final ScrollController _carouselController = ScrollController();
  int _activeIndex = 0;
  bool _isAnimatingProgrammatically = false;

  int _indexForPath(String path) {
    for (var i = 0; i < kDeckDestinations.length; i++) {
      if (path.startsWith(kDeckDestinations[i].route)) return i;
    }
    return 0;
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _activeIndex);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final location = GoRouterState.of(context).uri.path;
    final targetIdx = _indexForPath(location);
    if (targetIdx != _activeIndex && !_isAnimatingProgrammatically) {
      _activeIndex = targetIdx;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageController.hasClients) return;
        final current = _pageController.page?.round() ?? 0;
        if (current != targetIdx) {
          _isAnimatingProgrammatically = true;
          _pageController
              .animateToPage(
                targetIdx,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
              )
              .whenComplete(() => _isAnimatingProgrammatically = false);
        }
        _scrollCarouselTo(targetIdx);
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _carouselController.dispose();
    super.dispose();
  }

  void _scrollCarouselTo(int index) {
    if (!_carouselController.hasClients) return;
    const itemWidth = 112.0;
    final targetOffset = (index * itemWidth - 60.0)
        .clamp(0.0, _carouselController.position.maxScrollExtent);
    _carouselController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _selectPage(int index) {
    if (index == _activeIndex) return;
    HapticFeedback.selectionClick();
    ref.read(batInteractionPulseProvider.notifier).state++;
    setState(() => _activeIndex = index);
    _scrollCarouselTo(index);

    if (_pageController.hasClients) {
      _isAnimatingProgrammatically = true;
      _pageController
          .animateToPage(
            index,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() => _isAnimatingProgrammatically = false);
    }

    final route = kDeckDestinations[index].route;
    if (GoRouterState.of(context).uri.path != route) {
      context.go(route);
    }
  }

  void _onPageSwiped(int index) {
    if (_isAnimatingProgrammatically) return;
    HapticFeedback.selectionClick();
    ref.read(batInteractionPulseProvider.notifier).state++;
    setState(() => _activeIndex = index);
    _scrollCarouselTo(index);

    final route = kDeckDestinations[index].route;
    if (GoRouterState.of(context).uri.path != route) {
      context.go(route);
    }
  }

  Future<void> _handleExportCsv() async {
    final entries = ref.read(filteredAuditLogsProvider).valueOrNull ?? const [];
    if (entries.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.surfaceRaised,
          content: Text('Tidak ada data Audit Log untuk diekspor.'),
        ),
      );
      return;
    }

    ref.read(auditLogExportBusyProvider.notifier).state = true;
    try {
      await AuditLogExporter.exportCSV(entries);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.redDim,
            content: Text('GAGAL EKSPOR CSV: $e'),
          ),
        );
      }
    } finally {
      ref.read(auditLogExportBusyProvider.notifier).state = false;
    }
  }

  Future<void> _showSessionDialog() async {
    final guardState = ref.read(sessionGuardProvider);
    final mins = (guardState.remainingSeconds / 60).ceil();

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'SESSION SECURITY',
          style: AppTextStyles.headerMedium,
        ),
        content: Text(
          'Auto-lock aktif dalam ~$mins menit idle atau 5 menit di background.\n\n'
          'Pilih LOCK untuk mengakhiri sesi peneliti sekarang.',
          style: AppTextStyles.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('cancel'),
            child: Text(
              'BATAL',
              style: AppTextStyles.badge.copyWith(color: AppColors.textSecondary),
            ),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop('logout'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.redAlert,
              side: const BorderSide(color: AppColors.redAlert),
            ),
            child: const Text('LOCK & LOGOUT'),
          ),
        ],
      ),
    );

    if (action == 'logout') {
      try {
        await ref.read(authServiceProvider).signOut();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.redDim,
              content: Text('LOGOUT ERROR: $e'),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep background SC1 batching, RFID correlation, and SessionGuard alive
    ref.watch(sc1BatchProvider);
    ref.watch(rfidSessionProvider);
    ref.watch(sessionGuardProvider);

    final showFlightTransition = ref.watch(batFlightTransitionActiveProvider);
    final currentDest = kDeckDestinations[_activeIndex];
    final isAuditRoute = currentDest.route == '/audit';

    final now = ref.watch(clockTickProvider).valueOrNull ?? DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;

    final master = ref.watch(masterTelemetryProvider).valueOrNull ??
        NodeStatus.empty('master');
    final nodeA = ref.watch(nodeATelemetryProvider).valueOrNull ??
        NodeStatus.empty('node_a');
    final nodeB = ref.watch(nodeBTelemetryProvider).valueOrNull ??
        NodeStatus.empty('node_b');

    final exportBusy = ref.watch(auditLogExportBusyProvider);

    return Stack(
      children: [
        // Ambient seamless flying Bat layer behind the entire Dashboard deck
        const Positioned.fill(child: BatAmbientBackground()),

        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            titleSpacing: 12,
            title: Row(
              children: [
                const Hero(
                  tag: 'poka7_bat_mascot',
                  child: BatMascot(
                    size: 32,
                    ambientIdleOpacity: false,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Align(
                      key: ValueKey(currentDest.headerTitle),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        currentDest.headerTitle,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              if (isAuditRoute)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: TextButton.icon(
                    onPressed: exportBusy ? null : _handleExportCsv,
                    icon: exportBusy
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.matrixGreen,
                            ),
                          )
                        : const Icon(
                            Icons.download_rounded,
                            size: 16,
                            color: AppColors.matrixGreen,
                          ),
                    label: Text(
                      'CSV',
                      style: AppTextStyles.badge.copyWith(
                        color: AppColors.matrixGreen,
                      ),
                    ),
                  ),
                ),
              _NodeDot(label: 'M', online: master.isOnline(nowMs)),
              const SizedBox(width: 6),
              _NodeDot(label: 'A', online: nodeA.isOnline(nowMs)),
              const SizedBox(width: 6),
              _NodeDot(label: 'B', online: nodeB.isOnline(nowMs)),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Session Lock / Logout',
                onPressed: _showSessionDialog,
                icon: const Icon(
                  Icons.power_settings_new_rounded,
                  size: 20,
                  color: AppColors.redAlert,
                ),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(54),
              child: Container(
                height: 54,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.pureBlack.withValues(alpha: 0.72),
                  border: const Border(
                    top: BorderSide(color: AppColors.border, width: 1),
                  ),
                ),
                child: ListView.separated(
                  controller: _carouselController,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: kDeckDestinations.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final item = kDeckDestinations[index];
                    final selected = index == _activeIndex;
                    return GestureDetector(
                      onTap: () => _selectPage(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.matrixGreen.withValues(alpha: 0.18)
                              : AppColors.surface.withValues(alpha: 0.75),
                          border: Border.all(
                            color: selected
                                ? AppColors.matrixGreen
                                : AppColors.border,
                            width: selected ? 1.3 : 1,
                          ),
                          borderRadius:
                              BorderRadius.circular(AppColors.radiusMd),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: AppColors.matrixGreen
                                        .withValues(alpha: 0.25),
                                    blurRadius: 10,
                                  ),
                                ]
                              : const [],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.icon,
                              size: 14,
                              color: selected
                                  ? AppColors.matrixGreen
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              item.shortLabel,
                              style: AppTextStyles.badge.copyWith(
                                fontSize: 10.5,
                                color: selected
                                    ? AppColors.matrixGreen
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          body: PageView.builder(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            onPageChanged: _onPageSwiped,
            itemCount: kDeckDestinations.length,
            itemBuilder: (context, index) => kDeckDestinations[index].page,
          ),
        ),

        // Login-to-Dashboard Bat Flight Transition Overlay
        if (showFlightTransition)
          const Positioned.fill(
            child: BatFlightTransitionOverlay(),
          ),
      ],
    );
  }
}

class _NodeDot extends StatelessWidget {
  final String label;
  final bool online;

  const _NodeDot({
    required this.label,
    required this.online,
  });

  @override
  Widget build(BuildContext context) {
    final color = online ? AppColors.statusOk : AppColors.redAlert;
    return Tooltip(
      message: '$label: ${online ? "ONLINE" : "OFFLINE"}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.65),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: AppTextStyles.monoDim.copyWith(
              fontSize: 10,
              color: online ? AppColors.textSecondary : AppColors.redAlert,
            ),
          ),
        ],
      ),
    );
  }
}
