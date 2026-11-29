import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../providers/rf_provider.dart';

class RFPanel extends ConsumerStatefulWidget {
  const RFPanel({super.key});

  @override
  ConsumerState<RFPanel> createState() => _RFPanelState();
}

class _RFPanelState extends ConsumerState<RFPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _borderController;

  @override
  void initState() {
    super.initState();
    _borderController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _borderController.dispose();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final rfAsync = ref.watch(rfPanelStatusProvider);
    final liveDuration = ref.watch(rfLiveDurationSecondsProvider);

    return rfAsync.when(
      loading: () => const HackerLoadingIndicator(
        message: 'SYNCING RF 2.4GHz TELEMETRY...',
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: ErrorBanner(
          message: 'RF TELEMETRY ERROR: $err',
          onRetry: () => ref.invalidate(rfStatusProvider),
        ),
      ),
      data: (rf) {
        final active = rf.jammingActive;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: AnimatedBuilder(
            animation: _borderController,
            builder: (context, child) {
              final borderColor = active
                  ? Color.lerp(
                      AppColors.redDim,
                      AppColors.redAlert,
                      _borderController.value,
                    )!
                  : AppColors.border;

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: borderColor, width: 1),
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: child,
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header status label
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.redDim.withValues(alpha: 0.4)
                        : AppColors.surfaceRaised,
                    border: Border.all(
                      color: active ? AppColors.redAlert : AppColors.border,
                    ),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Text(
                    active
                        ? 'BARRAGE JAMMING — ACTIVE'
                        : 'BARRAGE JAMMING — INACTIVE',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.headerLarge.copyWith(
                      color:
                          active ? AppColors.redAlert : AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 2 Channel Displays
                Text('// DUAL NRF24L01 CHANNELS',
                    style: AppTextStyles.sectionTitle),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ChannelBox(
                        label: 'NRF24 #1',
                        channel: rf.channelNrf24_1,
                        active: active,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ChannelBox(
                        label: 'NRF24 #2',
                        channel: rf.channelNrf24_2,
                        active: active,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // TX Power & Live Duration Counter
                Row(
                  children: [
                    Expanded(
                      child: _StatBox(
                        label: 'TX POWER',
                        value: '+${rf.txPowerDbm} dBm',
                        color: AppColors.amber,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatBox(
                        label: 'DURATION',
                        value: _formatDuration(liveDuration),
                        color: active
                            ? AppColors.redAlert
                            : AppColors.matrixGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // RF Mode
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('RF MODE', style: AppTextStyles.bodySmall),
                    Text(rf.rfMode, style: AppTextStyles.monoData),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 14),

                // Target Description (read-only)
                Text('// TARGET DESCRIPTION (READ-ONLY)',
                    style: AppTextStyles.sectionTitle),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Text(
                    rf.targetDescription.isEmpty ? '—' : rf.targetDescription,
                    style: AppTextStyles.monoData,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ChannelBox extends StatelessWidget {
  final String label;
  final int channel;
  final bool active;

  const _ChannelBox({
    required this.label,
    required this.channel,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    final freqMhz = 2400 + channel;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bg,
        border: Border.all(
          color: active ? AppColors.redAlert : AppColors.borderBright,
        ),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label › CH $channel',
            style: AppTextStyles.badge.copyWith(
              color: active ? AppColors.redAlert : AppColors.cyan,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$freqMhz MHz',
            style: AppTextStyles.monoDim,
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bg,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.monoDim),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTextStyles.headerLarge.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
