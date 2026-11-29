import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/audit_log_provider.dart';
import '../widgets/log_filter_bar.dart';

class AuditLogPanel extends ConsumerWidget {
  const AuditLogPanel({super.key});

  static const int pageSize = 50;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(filteredAuditLogsProvider);
    final filter = ref.watch(auditLogFilterProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LogFilterBar(),
          const SizedBox(height: 12),
          Expanded(
            child: logsAsync.when(
              loading: () => const HackerLoadingIndicator(
                message: 'LOADING IMMUTABLE AUDIT LOGS...',
              ),
              error: (err, _) => ErrorBanner(
                message: 'FIRESTORE AUDIT LOG ERROR: $err',
                onRetry: () => ref.invalidate(auditLogProvider),
              ),
              data: (entries) {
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
                      '> TIDAK ADA ENTRI AUDIT LOG UNTUK FILTER INI.\n'
                      '> Audit log ditulis secara eksklusif oleh Cloud Functions (READ-ONLY).',
                      style: AppTextStyles.bodySmall,
                    ),
                  );
                }

                final totalPages = (entries.length / pageSize).ceil();
                final safePage =
                    filter.pageIndex.clamp(0, totalPages - 1);
                final start = safePage * pageSize;
                final end = (start + pageSize).clamp(0, entries.length);
                final pageEntries = entries.sublist(start, end);

                return Column(
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.vertical,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columns: const [
                                DataColumn(label: Text('TIMESTAMP')),
                                DataColumn(label: Text('NODE')),
                                DataColumn(label: Text('VECTOR')),
                                DataColumn(label: Text('EVENT TYPE')),
                                DataColumn(label: Text('TARGET')),
                              ],
                              rows: pageEntries.map((entry) {
                                final tsStr = entry.ts > 0
                                    ? DateFormat('yyyy-MM-dd HH:mm:ss').format(
                                        DateTime.fromMillisecondsSinceEpoch(
                                          entry.ts,
                                        ),
                                      )
                                    : '—';
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Text(tsStr, style: AppTextStyles.monoDim),
                                    ),
                                    DataCell(
                                      Text(
                                        entry.node,
                                        style: AppTextStyles.monoData,
                                      ),
                                    ),
                                    DataCell(
                                      StatusBadge.fromStatus(entry.vector),
                                    ),
                                    DataCell(
                                      Text(
                                        entry.eventType,
                                        style: AppTextStyles.badge.copyWith(
                                          color: AppColors.cyan,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        entry.target,
                                        style: AppTextStyles.tableCell,
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Pagination bar (50 rows per page, strictly read-only)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'SHOWING ${start + 1}–$end OF ${entries.length} (READ-ONLY)',
                          style: AppTextStyles.monoDim,
                        ),
                        Row(
                          children: [
                            OutlinedButton(
                              onPressed: safePage > 0
                                  ? () {
                                      ref
                                          .read(auditLogFilterProvider.notifier)
                                          .state = filter.copyWith(
                                        pageIndex: safePage - 1,
                                      );
                                    }
                                  : null,
                              child: const Text('PREV'),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${safePage + 1}/$totalPages',
                              style: AppTextStyles.monoData,
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: safePage < totalPages - 1
                                  ? () {
                                      ref
                                          .read(auditLogFilterProvider.notifier)
                                          .state = filter.copyWith(
                                        pageIndex: safePage + 1,
                                      );
                                    }
                                  : null,
                              child: const Text('NEXT'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
