import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

/// High-contrast modern cyberpunk error banner for Firebase and stream exceptions.
class ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final Color borderColor;
  final Color backgroundColor;

  const ErrorBanner({
    super.key,
    required this.message,
    this.onRetry,
    this.borderColor = AppColors.redAlert,
    this.backgroundColor = AppColors.redDim,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: backgroundColor.withValues(alpha: 0.34),
        border: Border.all(color: borderColor.withValues(alpha: 0.85), width: 1),
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        boxShadow: [
          BoxShadow(
            color: borderColor.withValues(alpha: 0.14),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: borderColor, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.monoData.copyWith(
                color: AppColors.textPrimary,
                fontSize: 12,
              ),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: borderColor,
                side: BorderSide(color: borderColor.withValues(alpha: 0.8)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'RETRY ALL',
                style: AppTextStyles.badge.copyWith(
                  color: borderColor,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
