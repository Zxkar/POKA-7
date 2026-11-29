import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';

class SecurityBadge extends StatelessWidget {
  final String securityType;

  const SecurityBadge({super.key, required this.securityType});

  @override
  Widget build(BuildContext context) {
    final label = securityType.toUpperCase();
    final color = AppColors.forSecurityType(label);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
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
