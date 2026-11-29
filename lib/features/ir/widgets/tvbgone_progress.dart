import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/ir_code.dart';
import '../../../shared/widgets/status_badge.dart';

class TVBGoneProgress extends StatelessWidget {
  final IRStatus status;

  const TVBGoneProgress({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final total = status.totalCodesDb;
    final current = status.tvbgoneIndex.clamp(0, total > 0 ? total : 999999);
    final progress = total > 0 ? (current / total).clamp(0.0, 1.0) : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border, width: 1),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('// TV-B GONE EXECUTION',
                    style: AppTextStyles.sectionTitle),
                StatusBadge.fromStatus(
                  status.captureMode == 'TVBGONE' ? status.status : 'IDLE',
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'CODE $current / $total',
                  style: AppTextStyles.badge.copyWith(
                    color: AppColors.matrixGreen,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '${(progress * 100).toStringAsFixed(1)}%',
                  style: AppTextStyles.monoData.copyWith(
                    color: AppColors.matrixGreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              color: AppColors.matrixGreen,
              backgroundColor: AppColors.surfaceRaised,
            ),
            const SizedBox(height: 22),
            Text('ACTIVE BRAND', style: AppTextStyles.monoDim),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.bg,
                border: Border.all(color: AppColors.borderBright),
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Text(
                status.tvbgoneBrand.isEmpty ? '—' : status.tvbgoneBrand,
                style: AppTextStyles.headerLarge.copyWith(
                  fontSize: 24,
                  color: AppColors.matrixGreen,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
