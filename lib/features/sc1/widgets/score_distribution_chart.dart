import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/sc1_result.dart';

class ScoreDistributionChart extends StatelessWidget {
  final List<SC1APResult> results;

  const ScoreDistributionChart({
    super.key,
    required this.results,
  });

  @override
  Widget build(BuildContext context) {
    final highCount =
        results.where((r) => r.category.toUpperCase() == 'HIGH').length;
    final medCount =
        results.where((r) => r.category.toUpperCase() == 'MEDIUM').length;
    final lowCount =
        results.where((r) => r.category.toUpperCase() == 'LOW').length;

    final maxVal = [highCount, medCount, lowCount, 1]
        .reduce((a, b) => a > b ? a : b)
        .toDouble();

    final bars = [
      (label: 'HIGH', count: highCount, color: AppColors.statusHigh),
      (label: 'MEDIUM', count: medCount, color: AppColors.statusMedium),
      (label: 'LOW', count: lowCount, color: AppColors.statusLow),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('// SCORE DISTRIBUTION', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 16),
          SizedBox(
            height: 190,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxVal + 2,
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
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppColors.surfaceRaised,
                    tooltipBorder:
                        const BorderSide(color: AppColors.borderBright),
                    tooltipPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final b = bars[group.x];
                      return BarTooltipItem(
                        '${b.label}: ${b.count} AP',
                        AppTextStyles.badge.copyWith(color: b.color),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= bars.length) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          '${bars[idx].count}',
                          style: AppTextStyles.badge.copyWith(
                            color: bars[idx].color,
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
                      reservedSize: 28,
                      interval: maxVal > 4 ? (maxVal / 4).ceilToDouble() : 1,
                      getTitlesWidget: (value, meta) => Text(
                        value.toInt().toString(),
                        style: AppTextStyles.monoDim,
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= bars.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            bars[idx].label,
                            style: AppTextStyles.badge.copyWith(
                              color: bars[idx].color,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(bars.length, (i) {
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: bars[i].count.toDouble(),
                        color: bars[i].color,
                        width: 34,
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
        ],
      ),
    );
  }
}
