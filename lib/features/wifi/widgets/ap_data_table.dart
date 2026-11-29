import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/wifi_provider.dart';
import 'pmf_badge.dart';
import 'security_badge.dart';

class APDataTable extends StatelessWidget {
  final List<APRowViewModel> rows;

  const APDataTable({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Text(
          '> TIDAK ADA DATA AP YANG COCOK DENGAN FILTER.',
          style: AppTextStyles.bodySmall,
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('SSID')),
              DataColumn(label: Text('CH'), numeric: true),
              DataColumn(label: Text('SECURITY')),
              DataColumn(label: Text('PMF')),
              DataColumn(label: Text('RSSI'), numeric: true),
              DataColumn(label: Text('SC1'), numeric: true),
              DataColumn(label: Text('LABEL')),
            ],
            rows: rows.map((row) {
              final ap = row.ap;
              final sc1 = row.sc1;
              final rssiColor = AppColors.forRssi(ap.rssiAvg);

              return DataRow(
                cells: [
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ap.ssid.isEmpty ? '<HIDDEN>' : ap.ssid,
                          style: AppTextStyles.tableCell,
                        ),
                        Text(
                          ap.bssid,
                          style: AppTextStyles.monoDim.copyWith(fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  DataCell(Text('${ap.channel}')),
                  DataCell(SecurityBadge(securityType: ap.securityType)),
                  DataCell(PMFBadge(pmfStatus: ap.pmfStatus)),
                  DataCell(
                    Text(
                      '${ap.rssiAvg.toStringAsFixed(1)} dBm',
                      style: AppTextStyles.monoData.copyWith(color: rssiColor),
                    ),
                  ),
                  DataCell(
                    sc1 != null
                        ? Text(
                            sc1.finalScore.toStringAsFixed(0),
                            style: AppTextStyles.badge.copyWith(
                              color: AppColors.forSC1Category(sc1.category),
                            ),
                          )
                        : Text('—', style: AppTextStyles.monoDim),
                  ),
                  DataCell(
                    sc1 != null
                        ? StatusBadge(
                            label: sc1.category,
                            color: AppColors.forSC1Category(sc1.category),
                          )
                        : Text('—', style: AppTextStyles.monoDim),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
