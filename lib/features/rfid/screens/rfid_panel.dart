import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/heartbeat.dart';
import '../../../core/models/rfid_payload.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/rfid_provider.dart';
import '../widgets/anomaly_summary.dart';
import '../widgets/heartbeat_monitor.dart';
import '../widgets/payload_log_table.dart';

class RFIDPanel extends ConsumerWidget {
  const RFIDPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fuzzerAsync = ref.watch(rfidFuzzerProvider);
    final victimAsync = ref.watch(victimHeartbeatProvider);
    final session = ref.watch(rfidSessionProvider);

    if (fuzzerAsync.isLoading && victimAsync.isLoading) {
      return const HackerLoadingIndicator(
        message: 'CONNECTING TO RFID FUZZER & VICTIM STREAMS...',
      );
    }

    final fuzzer = fuzzerAsync.valueOrNull ?? const RFIDPayload();
    final victim = victimAsync.valueOrNull ?? const Heartbeat();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (fuzzerAsync.hasError) ...[
            ErrorBanner(
              message: 'RFID FUZZER ERROR: ${fuzzerAsync.error}',
              onRetry: () => ref.invalidate(rfidFuzzerProvider),
            ),
            const SizedBox(height: 10),
          ],
          if (victimAsync.hasError) ...[
            ErrorBanner(
              message: 'VICTIM HEARTBEAT ERROR: ${victimAsync.error}',
              onRetry: () => ref.invalidate(victimHeartbeatProvider),
            ),
            const SizedBox(height: 10),
          ],

          // Section 1: Fuzzer Status
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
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
                    Expanded(
                      child: Text(
                        '// FUZZER STATUS (PN532)',
                        style: AppTextStyles.sectionTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge.fromStatus(fuzzer.fuzzerStatus),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('PAYLOAD TYPE', style: AppTextStyles.bodySmall),
                    Text(
                      fuzzer.payloadType,
                      style: AppTextStyles.badge.copyWith(
                        color: AppColors.amber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('SEQUENCE / LENGTH', style: AppTextStyles.bodySmall),
                    Text(
                      '#${fuzzer.payloadSequence} (${fuzzer.payloadLength} B)',
                      style: AppTextStyles.monoData,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceRaised,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: SelectableText(
                    fuzzer.payloadHex.isEmpty ? '00' : fuzzer.payloadHex,
                    style: AppTextStyles.monoData.copyWith(
                      fontSize: 11,
                      color: AppColors.matrixGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Section 2: Victim Heartbeat Monitor
          HeartbeatMonitor(heartbeat: victim),
          const SizedBox(height: 16),

          // Section 3: Payload Log
          Text(
            '// PAYLOAD LOG (${session.payloadLog.length})',
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: 8),
          PayloadLogTable(payloads: session.payloadLog),
          const SizedBox(height: 16),

          // Section 4: Anomaly Log
          Text(
            '// ANOMALY LOG — HEARTBEAT_TIMEOUT (${session.anomalies.length})',
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: 8),
          if (session.anomalies.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Text(
                '> TIDAK ADA EVENT HEARTBEAT_TIMEOUT TERDETEKSI.',
                style: AppTextStyles.bodySmall,
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.redDim),
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Column(
                children: session.anomalies.map((ev) {
                  final tsText = DateFormat('HH:mm:ss')
                      .format(DateTime.fromMillisecondsSinceEpoch(ev.ts));
                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.redDim.withValues(alpha: 0.28),
                      border: Border.all(color: AppColors.redAlert),
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$tsText | SEQ #${ev.triggerPayloadSeq} | ${ev.triggerPayloadType}',
                          style: AppTextStyles.badge.copyWith(
                            color: AppColors.redAlert,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'HEX: ${ev.triggerPayloadHex}',
                          style: AppTextStyles.monoData.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 16),

          // Section 5: Anomaly Summary
          AnomalySummary(
            countsByType: session.anomalyCountsByType,
            repeatedTypes: session.repeatedAnomalyTypes,
          ),
        ],
      ),
    );
  }
}
