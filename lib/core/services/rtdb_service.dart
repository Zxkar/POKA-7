import 'package:firebase_database/firebase_database.dart';
import '../models/ap_data.dart';
import '../models/ble_status.dart';
import '../models/heartbeat.dart';
import '../models/ir_code.dart';
import '../models/node_status.dart';
import '../models/probe_data.dart';
import '../models/rf_status.dart';
import '../models/rfid_payload.dart';

/// Firebase Realtime Database observer for POKA-7 telemetry & monitoring.
///
/// Security & Database Retention Guarantees:
/// - Never commands hardware or writes telemetry payloads.
/// - Applies FIFO bounded queries (`limitToLast`) on high-volume sniffer paths.
/// - Provides throttled TTL/FIFO pruning and explicit delete-only purge actions
///   to prevent RTDB storage overflow during extended lab sessions.
class RTDBService {
  final FirebaseDatabase _db;
  DateTime? _lastPruneAt;

  static const int maxApRecords = 200;
  static const int maxProbeRecords = 100;
  static const Duration pruneCooldown = Duration(minutes: 2);
  static const Duration defaultProbeTtl = Duration(minutes: 30);

  RTDBService(this._db);

  Stream<NodeStatus> watchNodeTelemetry(String nodeKey) {
    return _db.ref('telemetry/$nodeKey').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) {
        return NodeStatus.fromJson(value, nodeId: nodeKey);
      }
      return NodeStatus.empty(nodeKey);
    });
  }

  Stream<WiFiModeLock> watchWiFiModeLock() {
    return _db.ref('monitoring/wifi/mode_lock').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) {
        return WiFiModeLock.fromJson(value);
      }
      return const WiFiModeLock();
    });
  }

  /// Bounded AP Sniffer stream (FIFO cap of latest [maxApRecords] entries).
  Stream<Map<String, APData>> watchAPScan() {
    return _db
        .ref('monitoring/wifi/ap_scan')
        .orderByChild('ts_last_seen')
        .limitToLast(maxApRecords)
        .onValue
        .map((event) {
      final value = event.snapshot.value;
      final result = <String, APData>{};
      if (value is Map) {
        value.forEach((key, entry) {
          if (entry is Map) {
            final ap = APData.fromJson(entry, keyBssid: key.toString());
            if (ap.bssid.isNotEmpty) {
              result[ap.bssid] = ap;
            }
          }
        });
      }
      return result;
    });
  }

  /// Bounded Probe Sniffer stream (FIFO cap of latest [maxProbeRecords] entries).
  Stream<List<ProbeData>> watchProbeScan() {
    return _db
        .ref('monitoring/wifi/probe_scan')
        .orderByChild('ts')
        .limitToLast(maxProbeRecords)
        .onValue
        .map((event) {
      final value = event.snapshot.value;
      final list = <ProbeData>[];
      if (value is Map) {
        value.forEach((_, entry) {
          if (entry is Map) {
            list.add(ProbeData.fromJson(entry));
          }
        });
      } else if (value is List) {
        for (final entry in value) {
          if (entry is Map) {
            list.add(ProbeData.fromJson(entry));
          }
        }
      }
      list.sort((a, b) => b.ts.compareTo(a.ts));
      return list;
    });
  }

  Stream<BeaconFloodStatus> watchBeaconFlood() {
    return _db.ref('monitoring/wifi/beacon_flood').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) {
        return BeaconFloodStatus.fromJson(value);
      }
      return const BeaconFloodStatus();
    });
  }

  Stream<DeauthStatus> watchDeauth() {
    return _db.ref('monitoring/wifi/deauth').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) {
        return DeauthStatus.fromJson(value);
      }
      return const DeauthStatus();
    });
  }

  Stream<EvilTwinStatus> watchEvilTwin() {
    return _db.ref('monitoring/wifi/evil_twin').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) {
        return EvilTwinStatus.fromJson(value);
      }
      return const EvilTwinStatus();
    });
  }

  Stream<BLEStatus> watchBLEStatus() {
    return _db.ref('monitoring/ble').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) {
        return BLEStatus.fromJson(value);
      }
      return const BLEStatus();
    });
  }

  Stream<RFStatus> watchRFStatus() {
    return _db.ref('monitoring/rf').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) {
        return RFStatus.fromJson(value);
      }
      return const RFStatus();
    });
  }

  Stream<IRStatus> watchIRStatus() {
    return _db.ref('monitoring/ir').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) {
        return IRStatus.fromJson(value);
      }
      return const IRStatus();
    });
  }

  Stream<RFIDPayload> watchRFIDFuzzer() {
    return _db.ref('monitoring/rfid/fuzzer').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) {
        return RFIDPayload.fromJson(value);
      }
      return const RFIDPayload();
    });
  }

  Stream<Heartbeat> watchVictimHeartbeat() {
    return _db.ref('monitoring/rfid/victim').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) {
        return Heartbeat.fromJson(value);
      }
      return const Heartbeat();
    });
  }

  /// Throttled FIFO + TTL auto-pruner for `monitoring/wifi/probe_scan`.
  ///
  /// Deletes entries older than [maxAge] or exceeding [maxEntries] (keeping the
  /// newest entries). Executes at most once per [pruneCooldown] unless [force]
  /// is true, preventing RTDB write bursts/rate-limits.
  Future<int> pruneStaleProbes({
    Duration maxAge = defaultProbeTtl,
    int maxEntries = maxProbeRecords,
    bool force = false,
  }) async {
    final now = DateTime.now();
    if (!force &&
        _lastPruneAt != null &&
        now.difference(_lastPruneAt!) < pruneCooldown) {
      return 0;
    }
    _lastPruneAt = now;

    final ref = _db.ref('monitoring/wifi/probe_scan');
    final snapshot = await ref.get();
    final value = snapshot.value;
    if (value is! Map) return 0;

    final cutoffMs = now.subtract(maxAge).millisecondsSinceEpoch;
    final keyedEntries = <({String key, int ts})>[];

    value.forEach((k, v) {
      final keyStr = k.toString();
      var ts = 0;
      if (v is Map) {
        final rawTs = v['ts'];
        if (rawTs is int) {
          ts = rawTs;
        } else if (rawTs is num) {
          ts = rawTs.toInt();
        }
      }
      keyedEntries.add((key: keyStr, ts: ts));
    });

    // Sort oldest -> newest so FIFO removes oldest overflow first
    keyedEntries.sort((a, b) => a.ts.compareTo(b.ts));

    final deletions = <String, Object?>{};
    final overflowCount = keyedEntries.length - maxEntries;
    for (var i = 0; i < keyedEntries.length; i++) {
      final entry = keyedEntries[i];
      final isOverflow = i < overflowCount;
      final isExpired = entry.ts > 0 && entry.ts < cutoffMs;
      if (isOverflow || isExpired) {
        deletions[entry.key] = null;
      }
    }

    if (deletions.isEmpty) return 0;
    await ref.update(deletions);
    return deletions.length;
  }

  /// Manual researcher-triggered purge (delete-only) for `probe_scan`.
  Future<void> purgeProbeScan() =>
      _db.ref('monitoring/wifi/probe_scan').remove();

  /// Manual researcher-triggered purge (delete-only) for `ap_scan`.
  Future<void> purgeAPScan() => _db.ref('monitoring/wifi/ap_scan').remove();
}
