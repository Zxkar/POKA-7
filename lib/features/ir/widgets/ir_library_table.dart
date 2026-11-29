import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/ir_code.dart';

class IRLibraryTable extends StatelessWidget {
  final List<IRCode> codes;
  final Future<void> Function() onRefresh;

  const IRLibraryTable({
    super.key,
    required this.codes,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.matrixGreen,
      backgroundColor: AppColors.surfaceRaised,
      onRefresh: onRefresh,
      child: codes.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Text(
                    '> BELUM ADA KODE IR TERSIMPAN DI FIRESTORE (ir_library).\n'
                    '> Tarik ke bawah untuk memuat ulang.',
                    style: AppTextStyles.bodySmall,
                  ),
                ),
              ],
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border, width: 1),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('PROTOCOL')),
                        DataColumn(label: Text('HEX CODE')),
                        DataColumn(label: Text('DEVICE TYPE')),
                        DataColumn(label: Text('TIMESTAMP')),
                      ],
                      rows: codes.map((code) {
                        final tsStr = code.ts > 0
                            ? DateFormat('yyyy-MM-dd HH:mm:ss').format(
                                DateTime.fromMillisecondsSinceEpoch(code.ts),
                              )
                            : '—';
                        return DataRow(
                          cells: [
                            DataCell(
                              Text(
                                '${code.protocol} (${code.bits}b)',
                                style: AppTextStyles.badge.copyWith(
                                  color: AppColors.cyan,
                                ),
                              ),
                            ),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceRaised,
                                  border: Border.all(color: AppColors.border),
                                  borderRadius: BorderRadius.circular(12.0),
                                ),
                                child: Text(
                                  code.irHexCode,
                                  style: AppTextStyles.monoData.copyWith(
                                    color: AppColors.matrixGreen,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(Text(code.deviceType)),
                            DataCell(
                              Text(tsStr, style: AppTextStyles.monoDim),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
