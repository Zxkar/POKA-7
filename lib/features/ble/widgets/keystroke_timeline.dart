import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/ble_status.dart';

class KeystrokeTimeline extends StatelessWidget {
  final List<KeystrokeEntry> entries;

  const KeystrokeTimeline({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Text(
          '> BELUM ADA KEYSTROKE LOG YANG DITERIMA.',
          style: AppTextStyles.bodySmall,
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, idx) {
        final item = entries[idx];
        final tsFormatted = item.ts > 0
            ? DateFormat('HH:mm:ss.SSS')
                .format(DateTime.fromMillisecondsSinceEpoch(item.ts))
            : '--:--:--.---';

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border, width: 1),
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '#${(item.index + 1).toString().padLeft(2, '0')}',
                style: AppTextStyles.monoDim,
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceRaised,
                      border: Border.all(
                        color: AppColors.matrixGreen,
                        width: 1,
                      ),
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: Text(
                      '[${item.key}]',
                      style: AppTextStyles.badge.copyWith(
                        color: AppColors.matrixGreen,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '+${item.delayMs}ms',
                    style: AppTextStyles.monoDim.copyWith(
                      color: AppColors.amber,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                tsFormatted,
                style: AppTextStyles.monoDim,
              ),
            ],
          ),
        );
      },
    );
  }
}
