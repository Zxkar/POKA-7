import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/probe_data.dart';

class ProbeList extends StatelessWidget {
  final List<ProbeData> probes;

  const ProbeList({super.key, required this.probes});

  @override
  Widget build(BuildContext context) {
    if (probes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            '> BELUM ADA PROBE REQUEST TERDETEKSI.',
            style: AppTextStyles.bodySmall,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: probes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final probe = probes[index];
        final tsLabel = probe.ts > 0
            ? DateFormat('HH:mm:ss')
                .format(DateTime.fromMillisecondsSinceEpoch(probe.ts))
            : '--:--:--';
        final rssiColor = AppColors.forRssi(probe.rssi);

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border, width: 1),
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceRaised,
                      border: Border.all(color: AppColors.borderBright),
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: Text(
                      probe.macSrc,
                      style: AppTextStyles.monoData.copyWith(fontSize: 11),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      probe.ssidLookingFor.isEmpty
                          ? '<BROADCAST>'
                          : probe.ssidLookingFor,
                      style: AppTextStyles.monoData.copyWith(
                        color: AppColors.matrixGreen,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(tsLabel, style: AppTextStyles.monoDim),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    'RSSI: ${probe.rssi} dBm',
                    style: AppTextStyles.bodySmall.copyWith(color: rssiColor),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'CH: ${probe.channel}',
                    style: AppTextStyles.bodySmall,
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cyan.withValues(alpha: 0.12),
                      border: Border.all(color: AppColors.cyan),
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: Text(
                      '${probe.appearances60s}x/60s',
                      style: AppTextStyles.badge.copyWith(
                        color: AppColors.cyan,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
