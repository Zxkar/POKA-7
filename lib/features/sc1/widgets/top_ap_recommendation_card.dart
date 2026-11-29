import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/sc1_result.dart';
import '../../../shared/widgets/status_badge.dart';

class TopAPRecommendationCard extends StatelessWidget {
  final SC1APResult result;

  const TopAPRecommendationCard({
    super.key,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final catColor = AppColors.forSC1Category(result.category);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(
          color: result.rank == 1 ? AppColors.matrixGreen : AppColors.border,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '#${result.rank} PRIORITAS',
                style: AppTextStyles.badge.copyWith(
                  color: AppColors.matrixGreen,
                ),
              ),
              StatusBadge(label: result.category, color: catColor),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            result.ssid.isEmpty ? '<HIDDEN>' : result.ssid,
            style: AppTextStyles.headerMedium.copyWith(
              color: AppColors.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            result.bssid,
            style: AppTextStyles.monoDim,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                result.finalScore.toStringAsFixed(2),
                style: AppTextStyles.logo.copyWith(
                  fontSize: 28,
                  letterSpacing: 1.5,
                  color: catColor,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '/ 100  (RAW: ${result.rawScore}/85)',
                style: AppTextStyles.monoDim,
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Text(
            'R001: ${result.r001} | R002: ${result.r002} | R003: ${result.r003} | R004: ${result.r004}',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
