import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/ap_data.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../providers/wifi_provider.dart';
import '../widgets/ap_data_table.dart';
import '../widgets/attack_status_cards.dart';
import '../widgets/probe_list.dart';

class WiFiPanel extends ConsumerWidget {
  const WiFiPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.surface.withValues(alpha: 0.9),
            child: const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.center,
              labelPadding: EdgeInsets.symmetric(horizontal: 16),
              tabs: [
                Tab(text: 'AP SNIFFER'),
                Tab(text: 'PROBE SNIFFER'),
                Tab(text: 'ATTACK STATUS'),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              // Prevent horizontal gesture conflict with main swipeable POKA - 7 deck
              physics: NeverScrollableScrollPhysics(),
              children: [
                _APSnifferTab(),
                _ProbeSnifferTab(),
                _AttackStatusTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _confirmAndPurge({
  required BuildContext context,
  required String title,
  required String description,
  required Future<void> Function() action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: AppTextStyles.headerMedium),
      content: Text(description, style: AppTextStyles.bodySmall),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(
            'BATAL',
            style: AppTextStyles.badge.copyWith(color: AppColors.textSecondary),
          ),
        ),
        OutlinedButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.redAlert,
            side: const BorderSide(color: AppColors.redAlert),
          ),
          child: const Text('PURGE DATA'),
        ),
      ],
    ),
  );

  if (confirmed != true) return;
  try {
    await action();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.surfaceRaised,
          content: Text('Buffer RTDB berhasil dibersihkan.'),
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.redDim,
          content: Text('GAGAL PURGE RTDB: $e'),
        ),
      );
    }
  }
}

class _APSnifferTab extends ConsumerWidget {
  const _APSnifferTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modeLockAsync = ref.watch(wifiModeLockProvider);
    final filter = ref.watch(wifiAPFilterProvider);
    final rowsAsync = ref.watch(filteredAPRowsProvider);

    const filters = [
      (WiFiAPFilter.all, 'ALL'),
      (WiFiAPFilter.high, 'HIGH'),
      (WiFiAPFilter.medium, 'MEDIUM'),
      (WiFiAPFilter.low, 'LOW'),
      (WiFiAPFilter.open, 'OPEN'),
      (WiFiAPFilter.pmf, 'PMF'),
    ];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          modeLockAsync.when(
            data: (lock) {
              if (!lock.isLocked) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppColors.amber.withValues(alpha: 0.16),
                  border: Border.all(
                    color: AppColors.amber.withValues(alpha: 0.85),
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(AppColors.radiusMd),
                ),
                child: Text(
                  'TARGET LOCKED ► ${lock.targetSsid} [${lock.targetBssid}] CH:${lock.targetChannel}',
                  style: AppTextStyles.badge.copyWith(color: AppColors.amber),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (err, _) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ErrorBanner(
                message: 'MODE LOCK ERROR: $err',
                onRetry: () => retryAllTelemetryStreams(ref),
              ),
            ),
          ),

          // Filter Chips Bar + Purge Control
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: filters.map((item) {
                      final selected = filter == item.$1;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(item.$2),
                          selected: selected,
                          onSelected: (_) {
                            ref.read(wifiAPFilterProvider.notifier).state =
                                item.$1;
                          },
                          selectedColor:
                              AppColors.matrixGreen.withValues(alpha: 0.2),
                          side: BorderSide(
                            color: selected
                                ? AppColors.matrixGreen
                                : AppColors.border,
                          ),
                          labelStyle: AppTextStyles.badge.copyWith(
                            color: selected
                                ? AppColors.matrixGreen
                                : AppColors.textSecondary,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Purge AP Sniffer RTDB buffer',
                onPressed: () => _confirmAndPurge(
                  context: context,
                  title: 'PURGE AP SNIFFER?',
                  description:
                      'Hapus sementara buffer /monitoring/wifi/ap_scan di RTDB (maks FIFO 200 AP) untuk menjaga kapasitas database.',
                  action: () => ref.read(rtdbServiceProvider).purgeAPScan(),
                ),
                icon: const Icon(
                  Icons.delete_sweep_rounded,
                  color: AppColors.amber,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Expanded(
            child: rowsAsync.when(
              data: (rows) => APDataTable(rows: rows),
              loading: () => const HackerLoadingIndicator(
                message: 'LISTENING FOR AP BEACONS...',
              ),
              error: (err, _) => ErrorBanner(
                message: 'AP SNIFFER STREAM ERROR: $err',
                onRetry: () => retryAllTelemetryStreams(ref),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProbeSnifferTab extends ConsumerWidget {
  const _ProbeSnifferTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final probesAsync = ref.watch(probeScanProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'FIFO MAX 100 • TTL 30m',
                  style: AppTextStyles.monoDim.copyWith(
                    color: AppColors.greenDim,
                    fontSize: 10.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () async {
                  try {
                    final pruned = await ref
                        .read(rtdbServiceProvider)
                        .pruneStaleProbes(force: true);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: AppColors.surfaceRaised,
                          content: Text(
                            'Auto-prune selesai: $pruned entri lama dihapus.',
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: AppColors.redDim,
                          content: Text('PRUNE ERROR: $e'),
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.cleaning_services_rounded, size: 13),
                label: const Text('PRUNE'),
              ),
              const SizedBox(width: 6),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.redAlert,
                  side: BorderSide(
                    color: AppColors.redAlert.withValues(alpha: 0.75),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _confirmAndPurge(
                  context: context,
                  title: 'PURGE PROBE LOG?',
                  description:
                      'Hapus seluruh entri /monitoring/wifi/probe_scan di RTDB untuk mengosongkan ruang penyimpanan.',
                  action: () =>
                      ref.read(rtdbServiceProvider).purgeProbeScan(),
                ),
                icon: const Icon(Icons.delete_sweep_rounded, size: 13),
                label: const Text('PURGE'),
              ),
            ],
          ),
        ),
        Expanded(
          child: probesAsync.when(
            data: (probes) => ProbeList(probes: probes),
            loading: () => const HackerLoadingIndicator(
              message: 'LISTENING FOR PROBE REQUESTS...',
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: ErrorBanner(
                message: 'PROBE SNIFFER ERROR: $err',
                onRetry: () => retryAllTelemetryStreams(ref),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AttackStatusTab extends ConsumerWidget {
  const _AttackStatusTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beaconAsync = ref.watch(beaconFloodProvider);
    final deauthAsync = ref.watch(deauthStatusProvider);
    final evilTwinAsync = ref.watch(evilTwinStatusProvider);
    final apMap = ref.watch(apScanProvider).valueOrNull ?? const {};

    if (beaconAsync.isLoading &&
        deauthAsync.isLoading &&
        evilTwinAsync.isLoading) {
      return const HackerLoadingIndicator(
        message: 'LOADING WI-FI ATTACK STATUS...',
      );
    }

    final error = beaconAsync.error ?? deauthAsync.error ?? evilTwinAsync.error;
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: ErrorBanner(
          message: 'WI-FI ATTACK STATUS ERROR: $error',
          onRetry: () => retryAllTelemetryStreams(ref),
        ),
      );
    }

    final deauth = deauthAsync.valueOrNull ?? const DeauthStatus();
    final matchedAp = apMap[deauth.targetBssid];

    return AttackStatusCards(
      beaconFlood: beaconAsync.valueOrNull ?? const BeaconFloodStatus(),
      deauth: deauth,
      evilTwin: evilTwinAsync.valueOrNull ?? const EvilTwinStatus(),
      targetPmfStatus: matchedAp?.pmfStatus,
    );
  }
}
