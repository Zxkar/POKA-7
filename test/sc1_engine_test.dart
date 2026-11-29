import 'package:flutter_test/flutter_test.dart';
import 'package:poka7_app/features/sc1/logic/sc1_engine.dart';

APBatchRecord _makeAp({
  required String bssid,
  String ssid = 'TestAP',
  int channel = 6,
  String securityType = 'WPA2',
  String pmfStatus = 'NOT_DETECTED',
  double rssiAvg = -60,
  int tsFirstSeen = 1000,
  List<bool> presenceIntervals = const [true, true, true, true, true],
}) {
  return APBatchRecord(
    bssid: bssid,
    ssid: ssid,
    channel: channel,
    securityType: securityType,
    pmfStatus: pmfStatus,
    rssiAvg: rssiAvg,
    tsFirstSeen: tsFirstSeen,
    presenceIntervals: presenceIntervals,
  );
}

void main() {
  group('SC1Engine individual rules', () {
    test('R001 RSSI boundaries', () {
      expect(SC1Engine.scoreR001(-45), 30);
      expect(SC1Engine.scoreR001(-50), 30);
      expect(SC1Engine.scoreR001(-50.1), 20);
      expect(SC1Engine.scoreR001(-65), 20);
      expect(SC1Engine.scoreR001(-65.1), 10);
      expect(SC1Engine.scoreR001(-75), 10);
      expect(SC1Engine.scoreR001(-75.1), 0);
    });

    test('R002 Presence consistency intervals', () {
      expect(SC1Engine.scoreR002([false, false, false, false, false]), isNull);
      expect(SC1Engine.scoreR002([true, false, false, false, false]), 5);
      expect(SC1Engine.scoreR002([true, false, true, false, false]), 5);
      expect(SC1Engine.scoreR002([true, true, true, false, false]), 10);
      expect(SC1Engine.scoreR002([true, true, false, true, true]), 10);
      expect(SC1Engine.scoreR002([true, true, true, true, true]), 20);
    });

    test('R003 Security type scoring', () {
      expect(SC1Engine.scoreR003('OPEN'), 25);
      expect(SC1Engine.scoreR003('WEP'), 20);
      expect(SC1Engine.scoreR003('WPA'), 15);
      expect(SC1Engine.scoreR003('WPA2'), 5);
      expect(SC1Engine.scoreR003('WPA3'), 0);
    });

    test('R004 PMF flag scoring', () {
      expect(SC1Engine.scoreR004('NOT_DETECTED'), 10);
      expect(SC1Engine.scoreR004('PMF_CAPABLE'), 5);
      expect(SC1Engine.scoreR004('PMF_REQUIRED'), 0);
    });
  });

  group('SC1Engine batch analysis', () {
    test('returns insufficient when fewer than 10 unique APs', () {
      final batch = List.generate(
        9,
        (i) => _makeAp(bssid: 'AA:BB:CC:DD:EE:0$i'),
      );
      final map = {for (final ap in batch) ap.bssid: ap};

      final output = SC1Engine.analyze(batch, map);
      expect(output.insufficient, isTrue);
      expect(output.batchApCount, 9);
      expect(output.ranked, isEmpty);
      expect(output.top3, isEmpty);
    });

    test('normalizes score, excludes 0-interval APs, ranks and tie-breaks properly', () {
      final batch = <APBatchRecord>[
        // Max score: 30 + 20 + 25 + 10 = 85 -> 100.0 (HIGH)
        _makeAp(
          bssid: '00:00:00:00:00:01',
          ssid: 'MaxVulnAP',
          rssiAvg: -42,
          securityType: 'OPEN',
          pmfStatus: 'NOT_DETECTED',
          tsFirstSeen: 5000,
        ),
        // Tie on score (76.0) with AP_3 — weaker RSSI (-60 vs -55)
        _makeAp(
          bssid: '00:00:00:00:00:02',
          ssid: 'TieWeakerRssi',
          rssiAvg: -60,
          securityType: 'OPEN',
          pmfStatus: 'NOT_DETECTED',
          presenceIntervals: const [true, true, true, false, false], // 20+10+25+10=65 -> 76
          tsFirstSeen: 1000,
        ),
        // Tie on score (76.0) — stronger RSSI (-55), seen later
        _makeAp(
          bssid: '00:00:00:00:00:03',
          ssid: 'TieStrongerLater',
          rssiAvg: -55,
          securityType: 'OPEN',
          pmfStatus: 'NOT_DETECTED',
          presenceIntervals: const [true, true, true, false, false], // 65 -> 76
          tsFirstSeen: 2000,
        ),
        // Tie on BOTH score (76.0) AND RSSI (-55), seen EARLIER -> must outrank AP_3!
        _makeAp(
          bssid: '00:00:00:00:00:04',
          ssid: 'TieStrongerEarlier',
          rssiAvg: -55,
          securityType: 'OPEN',
          pmfStatus: 'NOT_DETECTED',
          presenceIntervals: const [true, true, true, false, false], // 65 -> 76
          tsFirstSeen: 1500,
        ),
        // Excluded AP: 0 presence intervals
        _makeAp(
          bssid: '00:00:00:00:00:05',
          ssid: 'ExcludedZeroInterval',
          presenceIntervals: const [false, false, false, false, false],
        ),
        // 5 filler low/medium APs to meet >=10 threshold
        for (var i = 6; i <= 10; i++)
          _makeAp(
            bssid: '00:00:00:00:00:${i.toString().padLeft(2, '0')}',
            ssid: 'SecureAP_$i',
            rssiAvg: -80,
            securityType: 'WPA3',
            pmfStatus: 'PMF_REQUIRED',
            presenceIntervals: const [true, false, false, false, false], // 0+5+0+0=5 -> 6 (LOW)
            tsFirstSeen: 1000 + i,
          ),
      ];

      final map = {for (final ap in batch) ap.bssid: ap};
      final output = SC1Engine.analyze(batch, map);

      expect(output.insufficient, isFalse);
      expect(output.batchApCount, 10);
      expect(output.ranked.length, 9); // 1 excluded (0 intervals)
      expect(output.top3.length, 3);

      // Rank 1: MaxVulnAP (100.0 HIGH)
      expect(output.ranked[0].bssid, '00:00:00:00:00:01');
      expect(output.ranked[0].rawScore, 85);
      expect(output.ranked[0].finalScore, 100.0);
      expect(output.ranked[0].category, 'HIGH');
      expect(output.ranked[0].rank, 1);

      // Rank 2: TieStrongerEarlier (-55 dBm, ts 1500)
      expect(output.ranked[1].bssid, '00:00:00:00:00:04');
      expect(output.ranked[1].finalScore, 76.0);
      expect(output.ranked[1].rank, 2);

      // Rank 3: TieStrongerLater (-55 dBm, ts 2000)
      expect(output.ranked[2].bssid, '00:00:00:00:00:03');
      expect(output.ranked[2].rank, 3);

      // Rank 4: TieWeakerRssi (-60 dBm)
      expect(output.ranked[3].bssid, '00:00:00:00:00:02');
      expect(output.ranked[3].rank, 4);

      // Lowest AP is LOW category
      expect(output.ranked.last.category, 'LOW');
      expect(output.ranked.last.finalScore, 6.0);
    });
  });
}
