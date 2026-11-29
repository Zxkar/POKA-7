import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/sc1_result.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/sc1_provider.dart';
import '../widgets/score_distribution_chart.dart';
import '../widgets/top_ap_recommendation_card.dart';

class SC1Panel extends ConsumerWidget {
  const SC1Panel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final batchState = ref.watch(sc1BatchProvider);
    final latestDocAsync = ref.watch(latestSC1DocumentProvider);

    final latestDoc = latestDocAsync.valueOrNull;
    final liveOutput = batchState.lastResult;

    final List<SC1APResult> ranked =
        (liveOutput != null && !liveOutput.insufficient)
            ? liveOutput.ranked
            : (latestDoc?.results ?? const []);
    final List<SC1APResult> top3 = ranked.take(3).toList();
    final DateTime? analyzedAt = batchState.lastAnalyzedAt ??
        (latestDoc != null && latestDoc.tsAnalyzed > 0
            ? DateTime.fromMillisecondsSinceEpoch(latestDoc.tsAnalyzed)
            : null);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Batch Status Banner
          _BatchStatusBanner(
            state: batchState,
            lastAnalyzedAt: analyzedAt,
          ),

          if (batchState.errorMessage != null) ...[
            const SizedBox(height: 10),
            ErrorBanner(message: batchState.errorMessage!),
          ],

          if (latestDocAsync.hasError) ...[
            const SizedBox(height: 10),
            ErrorBanner(
              message: 'FIRESTORE SC1 ERROR: ${latestDocAsync.error}',
              onRetry: () => ref.invalidate(latestSC1DocumentProvider),
            ),
          ],

          const SizedBox(height: 16),

          if (latestDocAsync.isLoading && ranked.isEmpty)
            const HackerLoadingIndicator(
              message: 'LOADING THREAT HEURISTICS HISTORY...',
            )
          else if (ranked.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.9),
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(AppColors.radiusMd),
              ),
              child: Text(
                '> BELUM ADA HASIL THREAT HEURISTICS ENGINE (SC1).\n'
                '> Evaluasi rule-based berjalan otomatis setelah batch AP Sniffer 5 menit ditutup dengan minimal 10 AP unik.',
                style: AppTextStyles.bodySmall,
              ),
            )
          else ...[
            // Score Distribution Chart
            ScoreDistributionChart(results: ranked),
            const SizedBox(height: 18),

            // Top 3 Recommendations
            Text('// TOP 3 RECOMMENDATIONS',
                style: AppTextStyles.sectionTitle),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final horizontal = constraints.maxWidth >= 780;
                if (horizontal) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < top3.length; i++) ...[
                        Expanded(
                          child: TopAPRecommendationCard(result: top3[i]),
                        ),
                        if (i < top3.length - 1) const SizedBox(width: 10),
                      ],
                    ],
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < top3.length; i++) ...[
                      TopAPRecommendationCard(result: top3[i]),
                      if (i < top3.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),

            const SizedBox(height: 18),

            // Ranked AP Table
            Text('// RANKED ACCESS POINTS (${ranked.length})',
                style: AppTextStyles.sectionTitle),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('RANK')),
                    DataColumn(label: Text('SSID')),
                    DataColumn(label: Text('BSSID')),
                    DataColumn(label: Text('SCORE'), numeric: true),
                    DataColumn(label: Text('CAT')),
                    DataColumn(label: Text('R001'), numeric: true),
                    DataColumn(label: Text('R002'), numeric: true),
                    DataColumn(label: Text('R003'), numeric: true),
                    DataColumn(label: Text('R004'), numeric: true),
                  ],
                  rows: ranked.map((ap) {
                    final isTop3 = ap.rank <= 3;
                    final catColor = AppColors.forSC1Category(ap.category);
                    return DataRow(
                      color: isTop3
                          ? WidgetStateProperty.all(
                              AppColors.matrixGreen.withValues(alpha: 0.06),
                            )
                          : null,
                      cells: [
                        DataCell(
                          Container(
                            padding: const EdgeInsets.only(left: 8),
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(
                                  color: isTop3
                                      ? AppColors.matrixGreen
                                      : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                            ),
                            child: Text(
                              '#${ap.rank}',
                              style: AppTextStyles.badge.copyWith(
                                color: isTop3
                                    ? AppColors.matrixGreen
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            ap.ssid.isEmpty ? '<HIDDEN>' : ap.ssid,
                            style: AppTextStyles.tableCell,
                          ),
                        ),
                        DataCell(
                          Text(ap.bssid, style: AppTextStyles.monoDim),
                        ),
                        DataCell(
                          Text(
                            ap.finalScore.toStringAsFixed(2),
                            style: AppTextStyles.badge.copyWith(color: catColor),
                          ),
                        ),
                        DataCell(
                          StatusBadge(label: ap.category, color: catColor),
                        ),
                        DataCell(Text('${ap.r001}')),
                        DataCell(Text('${ap.r002}')),
                        DataCell(Text('${ap.r003}')),
                        DataCell(Text('${ap.r004}')),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BatchStatusBanner extends StatelessWidget {
  final SC1BatchState state;
  final DateTime? lastAnalyzedAt;

  const _BatchStatusBanner({
    required this.state,
    required this.lastAnalyzedAt,
  });

  @override
  Widget build(BuildContext context) {
    switch (state.phase) {
      case BatchPhase.collecting:
        final progress =
            (SC1BatchNotifier.totalSeconds - state.secondsRemaining) /
                SC1BatchNotifier.totalSeconds;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.matrixGreen.withValues(alpha: 0.14),
            border: Border.all(color: AppColors.matrixGreen, width: 1),
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'MENGUMPULKAN DATA — ${state.secondsRemaining}s TERSISA',
                      style: AppTextStyles.badge.copyWith(
                        color: AppColors.matrixGreen,
                      ),
                    ),
                  ),
                  Text(
                    '${state.apCount} AP UNIK',
                    style: AppTextStyles.monoData.copyWith(
                      color: AppColors.matrixGreen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: AppColors.bg,
                color: AppColors.matrixGreen,
              ),
            ],
          ),
        );

      case BatchPhase.processing:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.amber.withValues(alpha: 0.18),
            border: Border.all(color: AppColors.amber, width: 1),
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.amber,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'MENGANALISIS...',
                style: AppTextStyles.badge.copyWith(color: AppColors.amber),
              ),
            ],
          ),
        );

      case BatchPhase.insufficient:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.redDim.withValues(alpha: 0.45),
            border: Border.all(color: AppColors.redAlert, width: 1),
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Text(
            'DATA TIDAK CUKUP — MINIMAL 10 AP UNIK (TERDETEKSI: ${state.apCount})',
            style: AppTextStyles.badge.copyWith(color: AppColors.redAlert),
          ),
        );

      case BatchPhase.results:
      case BatchPhase.idle:
        final tsText = lastAnalyzedAt != null
            ? DateFormat('yyyy-MM-dd HH:mm:ss').format(lastAnalyzedAt!)
            : 'MENUNGGU BATCH AP SNIFFER';
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border, width: 1),
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'ANALISIS TERAKHIR: $tsText',
                  style: AppTextStyles.badge.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              StatusBadge(
                label: state.phase == BatchPhase.results ? 'RESULTS' : 'IDLE',
                color: state.phase == BatchPhase.results
                    ? AppColors.matrixGreen
                    : AppColors.textSecondary,
              ),
            ],
          ),
        );
    }
  }
}
