import 'package:flutter_test/flutter_test.dart';
import 'package:poka7_app/core/config/auth_config.dart';
import 'package:poka7_app/core/models/ap_data.dart';
import 'package:poka7_app/core/services/rtdb_service.dart';
import 'package:poka7_app/core/services/session_guard.dart';
import 'package:poka7_app/core/models/audit_log_entry.dart';
import 'package:poka7_app/core/models/ble_status.dart';
import 'package:poka7_app/core/models/heartbeat.dart';
import 'package:poka7_app/core/models/ir_code.dart';
import 'package:poka7_app/core/models/node_status.dart';
import 'package:poka7_app/core/models/probe_data.dart';
import 'package:poka7_app/core/models/rf_status.dart';
import 'package:poka7_app/core/models/rfid_payload.dart';
import 'package:poka7_app/core/models/sc1_result.dart';
import 'package:poka7_app/features/audit_log/providers/audit_log_provider.dart';
import 'package:poka7_app/features/rfid/providers/rfid_provider.dart';

void main() {
  group('Core models JSON serialization', () {
    test('NodeStatus master online check and roundtrip', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final node = NodeStatus.fromJson({
        'ts': now - 2000,
        'uptime_s': 420,
        'battery_pct': 85,
        'wifi_connected': true,
        'firebase_ok': true,
        'active_vector': 'AP_SCAN',
      }, nodeId: 'master');

      expect(node.isOnline(now), isTrue);
      expect(node.isOnline(now + 15000), isFalse);
      expect(node.toJson()['battery_pct'], 85);
    });

    test('APData & EvilTwinStatus never expose password verbatim in toJson', () {
      final ap = APData.fromJson({
        'ssid': 'LabRouter',
        'channel': 6,
        'security_type': 'OPEN',
        'pmf_status': 'NOT_DETECTED',
        'rssi_avg': -48.5,
        'flags': ['OPEN_AP'],
        'ts_last_seen': 1762000000000,
      }, keyBssid: 'AA_BB_CC_DD_EE_FF');

      expect(ap.bssid, 'AA:BB:CC:DD:EE:FF');
      expect(ap.flags, ['OPEN_AP']);

      final et = EvilTwinStatus.fromJson({
        'evil_twin_ssid': 'LabRouter',
        'clients_connected': 1,
        'status': 'RUNNING',
        'captive_log': {
          '1762000500000': {
            'ts': 1762000500000,
            'input_email': 'researcher@lab.test',
            'input_password': 'supersecretpassword',
            'user_agent': 'Mozilla/5.0',
            'os_hint': 'ANDROID',
          },
        },
      });

      expect(et.captiveLog.length, 1);
      expect(et.captiveLog.first.hasPassword, isTrue);
      expect(et.captiveLog.first.toJson()['input_password'], '[CAPTURED]');
    });

    test('BLEStatus parses both Map and List keystroke_log', () {
      final ble = BLEStatus.fromJson({
        'hid_status': 'INJECTING',
        'pairing_method': 'JUST_WORKS',
        'target_os': 'WINDOWS',
        'payload_status': 'EXECUTING',
        'keystroke_log': [
          {'key': 'WIN+R', 'delay_ms': 0, 'ts': 1762001000000},
          {'key': 'e', 'delay_ms': 800, 'ts': 1762001800000},
        ],
      });

      expect(ble.hidStatus, 'INJECTING');
      expect(ble.keystrokeLog.length, 2);
      expect(ble.keystrokeLog[0].key, 'WIN+R');
      expect(ble.keystrokeLog[1].delayMs, 800);
    });

    test('ProbeData, RFStatus, IRCode, RFIDPayload, Heartbeat, SC1ResultDocument', () {
      final probe = ProbeData.fromJson({
        'mac_src': '11:22:33:44:55:66',
        'ssid_looking_for': 'CampusWiFi',
        'rssi': -62,
        'channel': 11,
        'appearances_60s': 4,
        'ts': 1762000000000,
      });
      expect(probe.appearances60s, 4);

      final rf = RFStatus.fromJson({
        'rf_mode': 'BARRAGE_JAMMING_2G4',
        'channel_nrf24_1': 25,
        'channel_nrf24_2': 60,
        'tx_power_dbm': 20,
        'jam_duration_s': 15,
        'jamming_active': true,
        'target_description': 'IoT Sensor Lab Unit 3',
      });
      expect(rf.jammingActive, isTrue);
      expect(rf.channelNrf24_2, 60);

      final ir = IRCode.fromJson({
        'protocol': 'NEC',
        'ir_hex_code': '20DF10EF',
        'bits': 32,
        'device_type': 'TV',
        'capture_mode': 'SNIFFING',
        'ts': 1762000000000,
      }, id: 'doc1');
      expect(ir.irHexCode, '20DF10EF');

      final hb = Heartbeat.fromJson({
        'ts_last_heartbeat': 1000,
        'last_received_payload_seq': 46,
        'reader_status': 'NORMAL',
      });
      expect(hb.elapsedMs(4500), 3500);

      final sc1Doc = SC1ResultDocument.fromJson({
        'batch_id': 'uuid-1234',
        'batch_start_ts': 1000,
        'batch_end_ts': 301000,
        'ap_count': 12,
        'results': [
          {
            'bssid': 'AA:BB:CC:DD:EE:FF',
            'ssid': 'OpenLab',
            'r001': 30,
            'r002': 20,
            'r003': 25,
            'r004': 10,
            'raw': 85,
            'final': 100.0,
            'category': 'HIGH',
            'rank': 1,
          },
        ],
        'top_recommendations': ['AA:BB:CC:DD:EE:FF'],
        'ts_analyzed': 301500,
      }, docId: 'sc1_1');
      expect(sc1Doc.results.first.finalScore, 100.0);
    });
  });

  group('RFIDSessionNotifier anomaly correlation & REPEATED_ANOMALY', () {
    test('flags REPEATED_ANOMALY after 3 HEARTBEAT_TIMEOUT correlations', () {
      final notifier = RFIDSessionNotifier();
      for (var seq = 1; seq <= 3; seq++) {
        notifier.recordPayload(
          RFIDPayload(
            fuzzerStatus: 'FUZZING',
            payloadType: 'LENGTH_FUZZING',
            payloadSequence: seq,
            payloadHex: 'AABBCC0$seq',
            payloadLength: 32,
            ts: 1000 * seq,
          ),
        );
        notifier.onHeartbeatTimeoutChanged(true);
        notifier.onHeartbeatTimeoutChanged(false);
      }

      expect(notifier.state.anomalies.length, 3);
      expect(notifier.state.anomalyCountsByType['LENGTH_FUZZING'], 3);
      expect(
        notifier.state.repeatedAnomalyTypes.contains('LENGTH_FUZZING'),
        isTrue,
      );
    });
  });

  group('AuditLogExporter CSV output', () {
    test('encodes AuditLogEntry rows with header', () {
      final entries = [
        const AuditLogEntry(
          id: '1',
          ts: 1762000000000,
          node: 'MASTER',
          vector: 'SC1',
          eventType: 'SC1_EXECUTED',
          target: 'BATCH_01',
        ),
      ];
      final csvOut = AuditLogExporter.buildCsvContent(entries);
      expect(csvOut, contains('Timestamp,Node,Vector,Event Type,Target'));
      expect(csvOut, contains('MASTER,SC1,SC1_EXECUTED,BATCH_01'));
    });
  });

  group('AuthConfig username-to-email mapping', () {
    test('maps single-account username POKA7 to configured researcher email', () {
      expect(AuthConfig.resolveEmail('POKA7'), 'poka7@poka7.lab.local');
      expect(AuthConfig.resolveEmail('  poka7  '), 'poka7@poka7.lab.local');
      expect(
        AuthConfig.resolveEmail('custom@lab.ac.id'),
        'custom@lab.ac.id',
      );
    });
  });

  group('Retention caps & SessionGuard defaults', () {
    test('enforces bounded FIFO limits and conservative session timeouts', () {
      expect(RTDBService.maxProbeRecords, lessThanOrEqualTo(100));
      expect(RTDBService.maxApRecords, lessThanOrEqualTo(200));
      expect(RTDBService.pruneCooldown, const Duration(minutes: 2));
      expect(SessionGuardNotifier.defaultIdleTimeout, const Duration(minutes: 15));
      expect(SessionGuardNotifier.defaultBackgroundTimeout, const Duration(minutes: 5));
    });
  });
}
