import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';

/// Full-width 24sp BLE HID status badge with blink (ADVERTISING) and pulse (INJECTING).
class HIDStatusBadge extends StatefulWidget {
  final String status;

  const HIDStatusBadge({super.key, required this.status});

  @override
  State<HIDStatusBadge> createState() => _HIDStatusBadgeState();
}

class _HIDStatusBadgeState extends State<HIDStatusBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final upper = widget.status.toUpperCase();
    final isBlink = upper == 'ADVERTISING';
    final isPulse = upper == 'INJECTING';

    final Color fgColor;
    final Color bgColor;
    switch (upper) {
      case 'ADVERTISING':
        fgColor = AppColors.cyan;
        bgColor = AppColors.cyan.withValues(alpha: 0.14);
      case 'PAIRED':
        fgColor = AppColors.amber;
        bgColor = AppColors.amber.withValues(alpha: 0.16);
      case 'INJECTING':
        fgColor = AppColors.redAlert;
        bgColor = AppColors.redAlert.withValues(alpha: 0.2);
      case 'DONE':
        fgColor = AppColors.matrixGreen;
        bgColor = AppColors.matrixGreen.withValues(alpha: 0.16);
      case 'FAILED':
        fgColor = AppColors.textPrimary;
        bgColor = AppColors.redAlert;
      case 'IDLE':
      default:
        fgColor = AppColors.textSecondary;
        bgColor = AppColors.surfaceRaised;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        double opacity = 1.0;
        double scale = 1.0;
        if (isBlink) {
          opacity = _controller.value > 0.4 ? 1.0 : 0.35;
        } else if (isPulse) {
          scale = 1.0 + (_controller.value * 0.015);
          opacity = 0.78 + (_controller.value * 0.22);
        }

        return Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: opacity,
            child: child,
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        decoration: BoxDecoration(
          color: bgColor,
          border: Border.all(
            color: upper == 'FAILED' ? AppColors.redAlert : fgColor,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Text(
          upper,
          textAlign: TextAlign.center,
          style: AppTextStyles.headerLarge.copyWith(
            fontSize: 24,
            letterSpacing: 3.0,
            color: fgColor,
          ),
        ),
      ),
    );
  }
}
