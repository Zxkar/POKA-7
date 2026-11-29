import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/node_status.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/mascot/bat_mascot.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/terminal_progress_bar.dart';
import '../../rfid/providers/rfid_provider.dart';
import '../widgets/connectivity_banner.dart';
import '../widgets/node_status_card.dart';
import '../widgets/vector_status_grid.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Color _batteryColor(int pct) {
    if (pct > 50) return AppColors.matrixGreen;
    if (pct >= 20) return AppColors.amber;
    return AppColors.redAlert;
  }

  Color _activeVectorColor(String vector) {
    switch (vector.toUpperCase()) {
      case 'IDLE':
        return AppColors.statusOffline;
      case 'AP_SCAN':
      case 'PROBE_SCAN':
      case 'IR_SNIFF':
        return AppColors.matrixGreen;
      default:
        return AppColors.redAlert;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockTickProvider).valueOrNull ?? DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;

    final masterAsync = ref.watch(masterTelemetryProvider);
    final nodeAAsync = ref.watch(nodeATelemetryProvider);
    final nodeBAsync = ref.watch(nodeBTelemetryProvider);

    final apCount = ref.watch(apScanProvider).valueOrNull?.length ?? 0;
    final irCount = ref.watch(irLibraryProvider).valueOrNull?.length ?? 0;
    final rfidAnomalyCount = ref.watch(rfidSessionProvider).anomalies.length;

    void handleRetryAll() => retryAllTelemetryStreams(ref);

    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Connectivity Banner / Error state with global RETRY ALL
              masterAsync.when(
                data: (master) => ConnectivityBanner(master: master),
                loading: () => const SizedBox.shrink(),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ErrorBanner(
                    message: 'MASTER TELEMETRY ERROR: $err',
                    onRetry: handleRetryAll,
                  ),
                ),
              ),

              // Section 1: Node Status Row (MASTER / NODE-A / NODE-B)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('// NODE TELEMETRY', style: AppTextStyles.sectionTitle),
                  Text(
                    '◄ SWIPE DECK ►',
                    style: AppTextStyles.monoDim.copyWith(
                      color: AppColors.greenDim,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (masterAsync.isLoading &&
                  nodeAAsync.isLoading &&
                  nodeBAsync.isLoading)
                const HackerLoadingIndicator(
                  message: 'VERIFYING AUTH & CONNECTING TO NODES...',
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: NodeStatusCard(
                        label: 'MASTER',
                        node: masterAsync.valueOrNull ??
                            NodeStatus.empty('master'),
                        nowMs: nowMs,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NodeStatusCard(
                        label: 'NODE-A',
                        node: nodeAAsync.valueOrNull ??
                            NodeStatus.empty('node_a'),
                        nowMs: nowMs,
                        showActiveTask: true,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NodeStatusCard(
                        label: 'NODE-B',
                        node: nodeBAsync.valueOrNull ??
                            NodeStatus.empty('node_b'),
                        nowMs: nowMs,
                        showReaderStatus: true,
                      ),
                    ),
                  ],
                ),

              if (nodeAAsync.hasError) ...[
                const SizedBox(height: 8),
                ErrorBanner(
                  message: 'NODE-A STREAM ERROR: ${nodeAAsync.error}',
                  onRetry: handleRetryAll,
                ),
              ],
              if (nodeBAsync.hasError) ...[
                const SizedBox(height: 8),
                ErrorBanner(
                  message: 'NODE-B STREAM ERROR: ${nodeBAsync.error}',
                  onRetry: handleRetryAll,
                ),
              ],

              const SizedBox(height: 18),

              // Section 2: Battery & Active Vector
              Text('// POWER & ACTIVE VECTOR',
                  style: AppTextStyles.sectionTitle),
              const SizedBox(height: 10),
              masterAsync.when(
                data: (master) {
                  final batt = master.batteryPct.clamp(0, 100);
                  final vecColor = _activeVectorColor(master.activeVector);
                  return CyberCard(
                    accentColor: vecColor,
                    glowing: master.activeVector.toUpperCase() != 'IDLE',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('BATTERY', style: AppTextStyles.bodySmall),
                            TerminalProgressBar(
                              progress: batt / 100.0,
                              segments: 10,
                              color: _batteryColor(batt),
                              trailingLabel: '$batt%',
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Divider(height: 1),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'ACTIVE VECTOR',
                              style: AppTextStyles.bodySmall,
                            ),
                            StatusBadge(
                              label: master.activeVector.toUpperCase(),
                              color: vecColor,
                              filled: true,
                              large: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
                loading: () => const HackerLoadingIndicator(
                  message: 'READING MASTER STATUS...',
                  compact: true,
                ),
                error: (err, _) => ErrorBanner(
                  message: 'BATTERY / VECTOR ERROR: $err',
                  onRetry: handleRetryAll,
                ),
              ),

              const SizedBox(height: 14),

              // Summary stats strip
              Row(
                children: [
                  Expanded(
                    child: _MetricChip(
                      label: 'TOTAL AP',
                      value: '$apCount',
                      color: AppColors.matrixGreen,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MetricChip(
                      label: 'IR CODES',
                      value: '$irCount',
                      color: AppColors.cyan,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MetricChip(
                      label: 'RFID ANOMALY',
                      value: '$rfidAnomalyCount',
                      color: rfidAnomalyCount > 0
                          ? AppColors.redAlert
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Section 3: Vector Status Grid (5 rows)
              Text('// VECTOR STATUS MATRIX',
                  style: AppTextStyles.sectionTitle),
              const SizedBox(height: 10),
              const VectorStatusGrid(),
            ],
          ),
        ),

        // Corner ambient reactive Bat badge
        const Positioned(
          right: 16,
          bottom: 16,
          child: IgnorePointer(
            child: BatMascot(
              size: 52,
              ambientIdleOpacity: true,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return CyberCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      accentColor: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.monoDim.copyWith(fontSize: 10),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.headerLarge.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
