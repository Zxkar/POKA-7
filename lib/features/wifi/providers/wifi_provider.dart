import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/ap_data.dart';
import '../../../core/models/sc1_result.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../sc1/providers/sc1_provider.dart';

enum WiFiAPFilter { all, high, medium, low, open, pmf }

final wifiAPFilterProvider =
    StateProvider<WiFiAPFilter>((ref) => WiFiAPFilter.all);

class APRowViewModel {
  final APData ap;
  final SC1APResult? sc1;

  const APRowViewModel({
    required this.ap,
    this.sc1,
  });
}

/// Filtered and sorted Access Point rows combining live RTDB AP Sniffer data
/// with available SC1 scoring results.
final filteredAPRowsProvider = Provider<AsyncValue<List<APRowViewModel>>>((ref) {
  final apAsync = ref.watch(apScanProvider);
  final filter = ref.watch(wifiAPFilterProvider);
  final sc1ByBssid = ref.watch(sc1ResultsByBssidProvider);

  return apAsync.whenData((apMap) {
    final rows = apMap.values
        .map((ap) => APRowViewModel(ap: ap, sc1: sc1ByBssid[ap.bssid]))
        .where((row) {
      switch (filter) {
        case WiFiAPFilter.all:
          return true;
        case WiFiAPFilter.high:
          return row.sc1?.category.toUpperCase() == 'HIGH';
        case WiFiAPFilter.medium:
          return row.sc1?.category.toUpperCase() == 'MEDIUM';
        case WiFiAPFilter.low:
          return row.sc1?.category.toUpperCase() == 'LOW';
        case WiFiAPFilter.open:
          return row.ap.securityType.toUpperCase() == 'OPEN' ||
              row.ap.flags.any((f) => f.toUpperCase() == 'OPEN_AP');
        case WiFiAPFilter.pmf:
          return row.ap.pmfStatus.toUpperCase() != 'NOT_DETECTED';
      }
    }).toList();

    rows.sort((a, b) {
      if (a.sc1 != null && b.sc1 != null) {
        return a.sc1!.rank.compareTo(b.sc1!.rank);
      }
      if (a.sc1 != null) return -1;
      if (b.sc1 != null) return 1;
      return b.ap.rssiAvg.compareTo(a.ap.rssiAvg);
    });

    return rows;
  });
});
