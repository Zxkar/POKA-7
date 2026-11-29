import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/ble_provider.dart';
import '../widgets/hid_status_badge.dart';
import '../widgets/keystroke_timeline.dart';

class BLEPanel extends ConsumerWidget {
  const BLEPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bleAsync = ref.watch(blePanelStatusProvider);

    return bleAsync.when(
      loading: () => const HackerLoadingIndicator(
        message: 'CONNECTING TO BLE HID STREAM...',
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: ErrorBanner(
          message: 'BLE TELEMETRY ERROR: $err',
          onRetry: () => ref.invalidate(bleStatusProvider),
        ),
      ),
      data: (ble) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('// BLE HID STATUS', style: AppTextStyles.sectionTitle),
              const SizedBox(height: 10),
              HIDStatusBadge(status: ble.hidStatus),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.border, width: 1),
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('TARGET OS', style: AppTextStyles.bodySmall),
                        StatusBadge(
                          label: ble.targetOs,
                          color: ble.targetOs == 'WINDOWS'
                              ? AppColors.cyan
                              : AppColors.textSecondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('PAIRING METHOD', style: AppTextStyles.bodySmall),
                        Text(ble.pairingMethod, style: AppTextStyles.monoData),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('PAYLOAD STATUS', style: AppTextStyles.bodySmall),
                        StatusBadge.fromStatus(ble.payloadStatus),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                '// KEYSTROKE TIMELINE (${ble.keystrokeLog.length})',
                style: AppTextStyles.sectionTitle,
              ),
              const SizedBox(height: 10),
              KeystrokeTimeline(entries: ble.keystrokeLog),
            ],
          ),
        );
      },
    );
  }
}
