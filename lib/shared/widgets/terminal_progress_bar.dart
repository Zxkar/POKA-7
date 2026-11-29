import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

/// ASCII-style terminal progress bar, e.g. `[████████──] 85%`.
class TerminalProgressBar extends StatelessWidget {
  final double progress; // 0.0 .. 1.0
  final int segments;
  final Color color;
  final String? trailingLabel;

  const TerminalProgressBar({
    super.key,
    required this.progress,
    this.segments = 10,
    required this.color,
    this.trailingLabel,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final filledCount = (clamped * segments).round().clamp(0, segments);
    final emptyCount = segments - filledCount;
    final filledStr = '█' * filledCount;
    final emptyStr = '─' * emptyCount;
    final pctLabel = trailingLabel ?? '${(clamped * 100).round()}%';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('[', style: AppTextStyles.monoData.copyWith(color: AppColors.textSecondary)),
        Text(filledStr, style: AppTextStyles.monoData.copyWith(color: color)),
        Text(emptyStr, style: AppTextStyles.monoData.copyWith(color: AppColors.textDim)),
        Text(']', style: AppTextStyles.monoData.copyWith(color: AppColors.textSecondary)),
        const SizedBox(width: 8),
        Text(
          pctLabel,
          style: AppTextStyles.badge.copyWith(color: color),
        ),
      ],
    );
  }
}
