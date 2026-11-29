import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../providers/rfid_provider.dart';

class AnomalySummary extends StatelessWidget {
  final Map<String, int> countsByType;
  final Set<String> repeatedTypes;

  const AnomalySummary({
    super.key,
    required this.countsByType,
    required this.repeatedTypes,
  });

  static const Map<String, String> _shortLabels = {
    'LENGTH_FUZZING': 'LEN',
    'INVALID_ATQA_SAK': 'ATQA',
    'MIFARE_MALFORMED': 'MIFARE',
    'SIGNAL_INTERRUPT': 'SIGINT',
  };

  @override
  Widget build(BuildContext context) {
    final counts = kRfidPayloadTypes
        .map((type) => countsByType[type] ?? 0)
        .toList();
    final maxVal = counts.fold<int>(1, (prev, el) => el > prev ? el : prev);

    return Container(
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
          Text('// ANOMALY SUMMARY PER PAYLOAD TYPE',
              style: AppTextStyles.sectionTitle),
          const SizedBox(height: 16),
          SizedBox(
            height: 185,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: (maxVal + 2).toDouble(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AppColors.border,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: const Border(
                    bottom: BorderSide(color: AppColors.borderBright, width: 1),
                    left: BorderSide(color: AppColors.borderBright, width: 1),
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (value, _) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= counts.length) {
                          return const SizedBox.shrink();
                        }
                        final type = kRfidPayloadTypes[idx];
                        final repeated = repeatedTypes.contains(type);
                        return Text(
                          '${counts[idx]}',
                          style: AppTextStyles.badge.copyWith(
                            color: repeated
                                ? AppColors.amber
                                : AppColors.redAlert,
                          ),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      interval: maxVal > 4 ? (maxVal / 4).ceilToDouble() : 1,
                      getTitlesWidget: (v, _) => Text(
                        v.toInt().toString(),
                        style: AppTextStyles.monoDim,
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= kRfidPayloadTypes.length) {
                          return const SizedBox.shrink();
                        }
                        final type = kRfidPayloadTypes[idx];
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            _shortLabels[type] ?? type,
                            style: AppTextStyles.badge.copyWith(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(kRfidPayloadTypes.length, (i) {
                  final type = kRfidPayloadTypes[i];
                  final isRepeated = repeatedTypes.contains(type);
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: counts[i].toDouble(),
                        color:
                            isRepeated ? AppColors.amber : AppColors.redAlert,
                        width: 28,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(2.0),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 10),
          // Breakdown rows with REPEATED_ANOMALY amber highlight for 3+ correlations
          for (final type in kRfidPayloadTypes) ...[
            Builder(
              builder: (context) {
                final count = countsByType[type] ?? 0;
                final isRepeated = count >= 3 || repeatedTypes.contains(type);
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isRepeated
                        ? AppColors.amber.withValues(alpha: 0.18)
                        : AppColors.bg,
                    border: Border.all(
                      color: isRepeated ? AppColors.amber : AppColors.border,
                    ),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          type,
                          style: AppTextStyles.monoData.copyWith(
                            fontSize: 11,
                            color: isRepeated
                                ? AppColors.amber
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (isRepeated) ...[
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.amber),
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                          child: Text(
                            'REPEATED_ANOMALY',
                            style: AppTextStyles.badge.copyWith(
                              fontSize: 9,
                              color: AppColors.amber,
                            ),
                          ),
                        ),
                      ],
                      Text(
                        '$count',
                        style: AppTextStyles.badge.copyWith(
                          color: isRepeated
                              ? AppColors.amber
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Status REPEATED_ANOMALY merupakan indikator penelitian, bukan pernyataan kerentanan yang terkonfirmasi.',
            style: AppTextStyles.monoDim.copyWith(
              fontStyle: FontStyle.italic,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
