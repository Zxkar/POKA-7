import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

/// Hacker-themed terminal loading indicator.
class HackerLoadingIndicator extends StatelessWidget {
  final String message;
  final bool compact;

  const HackerLoadingIndicator({
    super.key,
    this.message = 'SYNCING TELEMETRY...',
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.matrixGreen,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            message,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.matrixGreen),
          ),
        ],
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.matrixGreen,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '> $message',
              style: AppTextStyles.monoData.copyWith(color: AppColors.matrixGreen),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
