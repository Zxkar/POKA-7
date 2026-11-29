import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';

class PMFBadge extends StatelessWidget {
  final String pmfStatus;

  const PMFBadge({super.key, required this.pmfStatus});

  @override
  Widget build(BuildContext context) {
    switch (pmfStatus.toUpperCase()) {
      case 'PMF_REQUIRED':
        return _chip('REQ', AppColors.redAlert);
      case 'PMF_CAPABLE':
        return _chip('CAP', AppColors.amber);
      case 'NOT_DETECTED':
      default:
        return Text('—', style: AppTextStyles.monoDim);
    }
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        border: Border.all(color: color, width: 1),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Text(
        label,
        style: AppTextStyles.badge.copyWith(color: color, fontSize: 10),
      ),
    );
  }
}
