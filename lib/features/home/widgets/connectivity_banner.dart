import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/node_status.dart';

class ConnectivityBanner extends StatelessWidget {
  final NodeStatus master;

  const ConnectivityBanner({super.key, required this.master});

  @override
  Widget build(BuildContext context) {
    if (master.ts <= 0) {
      return const SizedBox.shrink();
    }

    final banners = <Widget>[];

    if (!master.firebaseOk) {
      banners.add(
        _BannerTile(
          text: 'FIREBASE OFFLINE — DATA MUNGKIN TERTUNDA',
          borderColor: AppColors.redAlert,
          backgroundColor: AppColors.redDim.withValues(alpha: 0.42),
          icon: Icons.cloud_off_rounded,
        ),
      );
    }

    if (!master.wifiConnected) {
      banners.add(
        _BannerTile(
          text: 'NODE OFFLINE — CACHING DATA',
          borderColor: AppColors.amber,
          backgroundColor: AppColors.amber.withValues(alpha: 0.16),
          icon: Icons.wifi_off_rounded,
        ),
      );
    }

    if (banners.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var i = 0; i < banners.length; i++) ...[
          banners[i],
          if (i < banners.length - 1) const SizedBox(height: 8),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

class _BannerTile extends StatelessWidget {
  final String text;
  final Color borderColor;
  final Color backgroundColor;
  final IconData icon;

  const _BannerTile({
    required this.text,
    required this.borderColor,
    required this.backgroundColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: backgroundColor,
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
          Icon(icon, color: borderColor, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.badge.copyWith(color: borderColor),
            ),
          ),
        ],
      ),
    );
  }
}
