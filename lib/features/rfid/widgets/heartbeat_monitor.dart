import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/heartbeat.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../shared/widgets/status_badge.dart';

class HeartbeatMonitor extends ConsumerStatefulWidget {
  final Heartbeat heartbeat;

  const HeartbeatMonitor({super.key, required this.heartbeat});

  @override
  ConsumerState<HeartbeatMonitor> createState() => _HeartbeatMonitorState();
}

class _HeartbeatMonitorState extends ConsumerState<HeartbeatMonitor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blinkController;

  @override
  void initState() {
    super.initState();
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _blinkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(clockTickProvider).valueOrNull ?? DateTime.now();
    final isTimeout = ref.watch(heartbeatTimeoutProvider);
    final elapsedMs = widget.heartbeat.elapsedMs(now.millisecondsSinceEpoch);

    final Color stateColor;
    final String stateLabel;
    final String elapsedText;

    if (elapsedMs < 0) {
      stateColor = AppColors.statusOffline;
      stateLabel = 'NO SIGNAL';
      elapsedText = '--.-s';
    } else if (isTimeout || elapsedMs > 3000) {
      stateColor = AppColors.redAlert;
      stateLabel = 'HEARTBEAT TIMEOUT';
      elapsedText = '${(elapsedMs / 1000).toStringAsFixed(1)}s';
    } else if (elapsedMs >= 2000) {
      stateColor = AppColors.amber;
      stateLabel = 'SLOW';
      elapsedText = '${(elapsedMs / 1000).toStringAsFixed(1)}s';
    } else {
      stateColor = AppColors.matrixGreen;
      stateLabel = 'ALIVE';
      elapsedText = '${(elapsedMs / 1000).toStringAsFixed(1)}s';
    }

    final shouldBlink = isTimeout || elapsedMs > 3000;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(
          color: shouldBlink ? AppColors.redAlert : AppColors.border,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '// VICTIM HEARTBEAT (NODE-B)',
                  style: AppTextStyles.sectionTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge.fromStatus(widget.heartbeat.readerStatus),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedBuilder(
            animation: _blinkController,
            builder: (context, child) {
              final opacity = shouldBlink
                  ? (_blinkController.value > 0.4 ? 1.0 : 0.25)
                  : 1.0;
              return Opacity(opacity: opacity, child: child);
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                color: stateColor.withValues(alpha: 0.14),
                border: Border.all(color: stateColor, width: 1.5),
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Column(
                children: [
                  Text(
                    elapsedText,
                    style: AppTextStyles.logo.copyWith(
                      fontSize: 34,
                      color: stateColor,
                      shadows: const [],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stateLabel,
                    style: AppTextStyles.badgeLarge.copyWith(color: stateColor),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'LAST RECEIVED PAYLOAD SEQ',
                style: AppTextStyles.bodySmall,
              ),
              Text(
                '#${widget.heartbeat.lastReceivedPayloadSeq}',
                style: AppTextStyles.badge.copyWith(color: AppColors.cyan),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
