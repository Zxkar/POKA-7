import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/rfid_payload.dart';

class PayloadLogTable extends StatelessWidget {
  final List<RFIDPayload> payloads;

  const PayloadLogTable({super.key, required this.payloads});

  @override
  Widget build(BuildContext context) {
    if (payloads.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Text(
          '> BELUM ADA PAYLOAD FUZZING TERCATAT.',
          style: AppTextStyles.bodySmall,
        ),
      );
    }

    return Container(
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
            DataColumn(label: Text('SEQ'), numeric: true),
            DataColumn(label: Text('TYPE')),
            DataColumn(label: Text('HEX')),
            DataColumn(label: Text('TIMESTAMP')),
          ],
          rows: payloads.take(50).map((p) {
            final tsText = p.ts > 0
                ? DateFormat('HH:mm:ss')
                    .format(DateTime.fromMillisecondsSinceEpoch(p.ts))
                : '--:--:--';
            return DataRow(
              cells: [
                DataCell(Text('#${p.payloadSequence}')),
                DataCell(
                  Text(
                    p.payloadType,
                    style: AppTextStyles.badge.copyWith(
                      color: AppColors.amber,
                      fontSize: 10,
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    p.payloadHex.isEmpty ? '—' : p.payloadHex,
                    style: AppTextStyles.monoData.copyWith(fontSize: 11),
                  ),
                ),
                DataCell(Text(tsText, style: AppTextStyles.monoDim)),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}
