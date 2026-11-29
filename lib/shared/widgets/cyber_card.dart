import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Modernized cyberpunk container with smooth 12px border radius, subtle neon
/// rim lighting, and dark translucent glass-like depth.
class CyberCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;
  final double radius;
  final bool glowing;
  final Color? backgroundColor;

  const CyberCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.accentColor,
    this.radius = AppColors.radiusMd,
    this.glowing = false,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final rim = accentColor ?? AppColors.matrixGreen;
    final borderColor = accentColor != null
        ? rim.withValues(alpha: glowing ? 0.85 : 0.45)
        : AppColors.matrixGreen.withValues(alpha: glowing ? 0.55 : 0.18);

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surface.withValues(alpha: 0.88),
        border: Border.all(color: borderColor, width: glowing ? 1.25 : 1),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: rim.withValues(alpha: glowing ? 0.16 : 0.06),
            blurRadius: glowing ? 16 : 10,
            spreadRadius: 0,
          ),
          const BoxShadow(
            color: Color(0x66000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}
