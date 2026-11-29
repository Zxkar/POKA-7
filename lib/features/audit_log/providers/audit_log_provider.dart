import 'dart:io';
import 'package:csv/csv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/models/audit_log_entry.dart';
import '../../../core/providers/firebase_providers.dart';

const List<String> kAuditNodeFilters = ['ALL', 'MASTER', 'NODE-A', 'NODE-B'];
const List<String> kAuditVectorFilters = [
  'ALL',
  'WIFI',
  'BLE',
  'RF',
  'IR',
  'RFID',
  'SC1',
];

class AuditLogFilterState {
  final String node;
  final String vector;
  final int pageIndex;

  const AuditLogFilterState({
    this.node = 'ALL',
    this.vector = 'ALL',
    this.pageIndex = 0,
  });

  AuditLogFilterState copyWith({
    String? node,
    String? vector,
    int? pageIndex,
  }) =>
      AuditLogFilterState(
        node: node ?? this.node,
        vector: vector ?? this.vector,
        pageIndex: pageIndex ?? this.pageIndex,
      );
}

final auditLogFilterProvider =
    StateProvider<AuditLogFilterState>((ref) => const AuditLogFilterState());

final auditLogExportBusyProvider = StateProvider<bool>((ref) => false);

/// Filtered read-only Audit Log entries from Cloud Firestore `audit_logs`.
final filteredAuditLogsProvider =
    Provider<AsyncValue<List<AuditLogEntry>>>((ref) {
  final logsAsync = ref.watch(auditLogProvider);
  final filter = ref.watch(auditLogFilterProvider);

  return logsAsync.whenData((entries) {
    return entries.where((e) {
      final nodeMatch = filter.node == 'ALL' ||
          e.node.toUpperCase().contains(filter.node.toUpperCase());
      final vectorMatch = filter.vector == 'ALL' ||
          e.vector.toUpperCase().contains(filter.vector.toUpperCase());
      return nodeMatch && vectorMatch;
    }).toList();
  });
});

class AuditLogExporter {
  AuditLogExporter._();

  static String buildCsvContent(List<AuditLogEntry> entries) {
    final rows = <List<dynamic>>[
      ['Timestamp', 'Node', 'Vector', 'Event Type', 'Target'],
      ...entries.map(
        (e) => [
          DateFormat('yyyy-MM-dd HH:mm:ss')
              .format(DateTime.fromMillisecondsSinceEpoch(e.ts)),
          e.node,
          e.vector,
          e.eventType,
          e.target,
        ],
      ),
    ];
    return csv.encode(rows);
  }

  /// Writes real CSV file to temp storage via `csv` + `path_provider`
  /// and shares it via `share_plus`.
  static Future<File> exportCSV(List<AuditLogEntry> entries) async {
    final csvData = buildCsvContent(entries);
    final directory = await getTemporaryDirectory();
    final file = File(
      '${directory.path}/poka7_audit_${DateTime.now().millisecondsSinceEpoch}.csv',
    );
    await file.writeAsString(csvData);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'POKA-7 Audit Log',
      ),
    );
    return file;
  }
}
