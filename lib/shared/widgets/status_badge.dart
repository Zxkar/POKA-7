import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

/// Reusable cyberpunk status badge with smooth rounded corners and neon rim glow.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool filled;
  final bool large;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.filled = false,
    this.large = false,
    this.icon,
  });

  factory StatusBadge.fromStatus(String status, {bool large = false}) {
    final upper = status.toUpperCase();
    final Color color;
    if (upper == 'RUNNING' ||
        upper == 'ACTIVE' ||
        upper == 'FUZZING' ||
        upper == 'INJECTING' ||
        upper == 'DEAUTH' ||
        upper == 'EVIL_TWIN' ||
        upper == 'BEACON_FLOOD' ||
        upper == 'RF_JAM' ||
        upper == 'BLE_HID' ||
        upper == 'RFID_FUZZ' ||
        upper == 'HIGH' ||
        upper == 'ERROR' ||
        upper == 'TIMEOUT' ||
        upper == 'FAILED' ||
        upper == 'PMF_REQUIRED') {
      color = AppColors.redAlert;
    } else if (upper == 'PAIRED' ||
        upper == 'MEDIUM' ||
        upper == 'SLOW' ||
        upper == 'LOCKED' ||
        upper == 'PROCESSING' ||
        upper == 'REPLAYING' ||
        upper == 'TVBGONE' ||
        upper == 'PMF_CAPABLE') {
      color = AppColors.amber;
    } else if (upper == 'ADVERTISING') {
      color = AppColors.cyan;
    } else if (upper == 'OK' ||
        upper == 'NORMAL' ||
        upper == 'ALIVE' ||
        upper == 'DONE' ||
        upper == 'LOW' ||
        upper == 'AP_SCAN' ||
        upper == 'PROBE_SCAN' ||
        upper == 'SNIFFING' ||
        upper == 'IR_SNIFF' ||
        upper == 'COLLECTING') {
      color = AppColors.matrixGreen;
    } else {
      color = AppColors.statusOffline;
    }

    return StatusBadge(
      label: upper,
      color: color,
      large: large,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = filled
        ? color.withValues(alpha: 0.22)
        : color.withValues(alpha: 0.12);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 14 : 9,
        vertical: large ? 7 : 4,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border.all(color: color.withValues(alpha: 0.8), width: 1),
        borderRadius: BorderRadius.circular(large ? 10.0 : AppColors.radiusSm),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.14),
            blurRadius: large ? 10 : 6,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: large ? 16 : 12, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: (large ? AppTextStyles.badgeLarge : AppTextStyles.badge)
                .copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
