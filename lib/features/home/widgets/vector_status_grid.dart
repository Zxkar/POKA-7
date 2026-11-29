import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/status_badge.dart';

class _VectorRowInfo {
  final String name;
  final String status;
  final int lastUpdateTs;
  final String route;

  const _VectorRowInfo({
    required this.name,
    required this.status,
    required this.lastUpdateTs,
    required this.route,
  });
}

class VectorStatusGrid extends ConsumerWidget {
  const VectorStatusGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apScan = ref.watch(apScanProvider).valueOrNull;
    final beacon = ref.watch(beaconFloodProvider).valueOrNull;
    final deauth = ref.watch(deauthStatusProvider).valueOrNull;
    final evilTwin = ref.watch(evilTwinStatusProvider).valueOrNull;
    final ble = ref.watch(bleStatusProvider).valueOrNull;
    final rf = ref.watch(rfStatusProvider).valueOrNull;
    final ir = ref.watch(irStatusProvider).valueOrNull;
    final rfid = ref.watch(rfidFuzzerProvider).valueOrNull;
    final victim = ref.watch(victimHeartbeatProvider).valueOrNull;
    final master = ref.watch(masterTelemetryProvider).valueOrNull;

    String wifiStatus = 'IDLE';
    if (evilTwin != null && evilTwin.status == 'RUNNING') {
      wifiStatus = 'EVIL_TWIN';
    } else if (deauth != null && deauth.status == 'RUNNING') {
      wifiStatus = 'DEAUTH';
    } else if (beacon != null && beacon.status == 'RUNNING') {
      wifiStatus = 'BEACON_FLOOD';
    } else if (master != null &&
        (master.activeVector == 'AP_SCAN' ||
            master.activeVector == 'PROBE_SCAN')) {
      wifiStatus = master.activeVector;
    } else if (apScan != null && apScan.isNotEmpty) {
      wifiStatus = 'AP_SCAN';
    }

    int wifiLastTs = 0;
    if (apScan != null && apScan.isNotEmpty) {
      for (final ap in apScan.values) {
        if (ap.tsLastSeen > wifiLastTs) wifiLastTs = ap.tsLastSeen;
      }
    }

    final bleLastTs = (ble != null && ble.keystrokeLog.isNotEmpty)
        ? ble.keystrokeLog.last.ts
        : (master?.ts ?? 0);

    final rfStatus = (rf?.jammingActive ?? false) ? 'ACTIVE' : 'IDLE';
    final irStatusText = ir == null
        ? 'IDLE'
        : (ir.captureMode != 'IDLE'
            ? ir.captureMode
            : (ir.replayStatus != 'IDLE' ? ir.replayStatus : ir.status));
    final rfidStatus = rfid?.fuzzerStatus ?? 'IDLE';
    final rfidLastTs =
        (victim?.tsLastHeartbeat ?? 0) > 0 ? victim!.tsLastHeartbeat : (rfid?.ts ?? 0);

    final rows = [
      _VectorRowInfo(
        name: 'WI-FI 802.11',
        status: wifiStatus,
        lastUpdateTs: wifiLastTs > 0 ? wifiLastTs : (master?.ts ?? 0),
        route: '/wifi',
      ),
      _VectorRowInfo(
        name: 'BLE 5.0 HID',
        status: ble?.hidStatus ?? 'IDLE',
        lastUpdateTs: bleLastTs,
        route: '/ble',
      ),
      _VectorRowInfo(
        name: 'RF 2.4GHz',
        status: rfStatus,
        lastUpdateTs: (rf?.ts ?? 0) > 0 ? rf!.ts : (master?.ts ?? 0),
        route: '/rf',
      ),
      _VectorRowInfo(
        name: 'INFRARED',
        status: irStatusText,
        lastUpdateTs: master?.ts ?? 0,
        route: '/ir',
      ),
      _VectorRowInfo(
        name: 'RFID 13.56MHz',
        status: rfidStatus,
        lastUpdateTs: rfidLastTs,
        route: '/rfid',
      ),
    ];

    return CyberCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              color: AppColors.surfaceRaised.withValues(alpha: 0.9),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text('VECTOR', style: AppTextStyles.tableHeader),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text('STATUS', style: AppTextStyles.tableHeader),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      'LAST UPDATE',
                      style: AppTextStyles.tableHeader,
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            for (var i = 0; i < rows.length; i++) ...[
              InkWell(
                onTap: () => context.go(rows[i].route),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: Text(
                          rows[i].name,
                          style: AppTextStyles.monoData,
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: StatusBadge.fromStatus(rows[i].status),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          _formatTs(rows[i].lastUpdateTs),
                          style: AppTextStyles.monoDim,
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (i < rows.length - 1) const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }

  static String _formatTs(int ts) {
    if (ts <= 0) return '--:--:--';
    return DateFormat('HH:mm:ss')
        .format(DateTime.fromMillisecondsSinceEpoch(ts));
  }
}
