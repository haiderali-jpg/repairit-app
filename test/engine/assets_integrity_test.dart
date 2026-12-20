import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/engine/engine.dart';

void main() {
  const expectedCategories = <String>{
    'Cooling & AC',
    'Electrical & UPS',
    'Internet & Routers',
    'Plumbing & Water',
    'Fans & Lighting',
    'Kitchen & Geyser',
    'Washing Machines',
    'Dispensers & Stabilizers',
  };

  const hardStopGuideIds = <String>[
    'microwave_runs_not_heating',
    'microwave_door_interlock_latch',
    'ac_indoor_coil_icing_airflow',
    'ac_outdoor_capacitor_check',
    'fridge_evaporator_frost_buildup',
    'fridge_compressor_clicking_relay',
    'ups_mains_charging_failure',
    'electric_geyser_lukewarm_thermostat',
    'washer_not_draining_coin_trap',
    'water_dispenser_thermostat_reset',
    'voltage_stabilizer_delay_cutoff',
  ];

  final emojiRegex = RegExp(
    r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]',
    unicode: true,
  );

  bool hasBom(List<int> bytes) {
    return bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF;
  }

  bool hasCycle(RepairGuide guide) {
    final byId = <String, DiagnosticNode>{
      for (final node in guide.diagnosticNodes) node.id: node,
    };
    final visiting = <String>{};
    final visited = <String>{};

    bool dfs(String nodeId) {
      if (visiting.contains(nodeId)) return true;
      if (visited.contains(nodeId)) return false;

      visiting.add(nodeId);
      final node = byId[nodeId];
      if (node != null && !node.isTerminal) {
        final targets = <String?>[
          node.yesNextNodeId,
          node.noNextNodeId,
          node.notSureNextNodeId,
        ];
        for (final target in targets) {
          if (target != null && dfs(target)) return true;
        }
      }
      visiting.remove(nodeId);
      visited.add(nodeId);
      return false;
    }

    for (final node in guide.diagnosticNodes) {
      if (dfs(node.id)) return true;
    }
    return false;
  }

  group('Bundled JSON assets integrity', () {
    test('guides.json and error_codes.json have no UTF-8 BOM or emojis', () {
      final guideBytes = File('assets/data/guides.json').readAsBytesSync();
      final codeBytes = File('assets/data/error_codes.json').readAsBytesSync();

      expect(hasBom(guideBytes), isFalse, reason: 'guides.json must not have BOM');
      expect(hasBom(codeBytes), isFalse, reason: 'error_codes.json must not have BOM');

      final guideText = utf8.decode(guideBytes);
      final codeText = utf8.decode(codeBytes);

      expect(emojiRegex.hasMatch(guideText), isFalse);
      expect(emojiRegex.hasMatch(codeText), isFalse);
    });

    test('guides.json has 38 valid guides across 8 categories with valid DAGs', () {
      final raw = jsonDecode(
        File('assets/data/guides.json').readAsStringSync(),
      ) as List<dynamic>;

      expect(raw.length, 38);

      final guides = raw
          .map((e) => RepairGuide.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();

      final ids = <String>{};
      final categoryCounts = <String, int>{};

      for (final rawItem in raw) {
        final map = Map<String, dynamic>.from(rawItem as Map);
        final diyMin = (map['diyCostPkrMin'] as num).toInt();
        final diyMax = (map['diyCostPkrMax'] as num).toInt();
        final techMin = (map['techCostPkrMin'] as num).toInt();
        final techMax = (map['techCostPkrMax'] as num).toInt();

        expect(diyMin, greaterThanOrEqualTo(0));
        expect(diyMax, greaterThanOrEqualTo(diyMin));
        expect(techMin, greaterThanOrEqualTo(0));
        expect(techMax, greaterThanOrEqualTo(techMin));
      }

      for (final guide in guides) {
        expect(guide.id, isNotEmpty);
        expect(ids.add(guide.id), isTrue, reason: 'Duplicate guide id: ${guide.id}');
        expect(expectedCategories.contains(guide.category), isTrue);
        categoryCounts[guide.category] =
            (categoryCounts[guide.category] ?? 0) + 1;
        expect(guide.title, isNotEmpty);
        expect(guide.estimatedMinutes, greaterThan(0),
            reason: 'Invalid estimatedMinutes in ${guide.id}');
        expect(guide.toolsNeeded, isNotEmpty,
            reason: 'Empty toolsNeeded in ${guide.id}');
        expect(guide.diagnosticNodes.length, greaterThanOrEqualTo(3));
        expect(guide.repairSteps, isNotEmpty);
        for (final step in guide.repairSteps) {
          expect(step.title, isNotEmpty);
          expect(step.instruction, isNotEmpty);
        }
        expect(hasCycle(guide), isFalse, reason: 'Cycle in guide ${guide.id}');

        final nodeIds = guide.diagnosticNodes.map((n) => n.id).toSet();
        expect(nodeIds.length, guide.diagnosticNodes.length,
            reason: 'Duplicate node ID in ${guide.id}');

        for (final node in guide.diagnosticNodes) {
          if (node.isTerminal) {
            expect(node.terminalSeverity, isNotNull);
            expect(node.terminalSummary, isNotNull);
            expect(node.terminalSummary, isNotEmpty);
          } else {
            expect(node.question, isNotEmpty);
            expect(node.notSureHint, isNotEmpty,
                reason: 'Missing notSureHint in ${guide.id}.${node.id}');
            expect(nodeIds.contains(node.yesNextNodeId), isTrue,
                reason: 'Dangling yesNextNodeId in ${guide.id}.${node.id}');
            expect(nodeIds.contains(node.noNextNodeId), isTrue,
                reason: 'Dangling noNextNodeId in ${guide.id}.${node.id}');
            expect(nodeIds.contains(node.notSureNextNodeId), isTrue,
                reason: 'Dangling notSureNextNodeId in ${guide.id}.${node.id}');
          }
        }
      }

      expect(categoryCounts.keys.toSet(), expectedCategories);
      for (final cat in expectedCategories) {
        expect(categoryCounts[cat], greaterThanOrEqualTo(2),
            reason: 'Expected at least 2 guides in $cat');
      }

      final byId = <String, RepairGuide>{for (final g in guides) g.id: g};
      for (final id in hardStopGuideIds) {
        final guide = byId[id];
        expect(guide, isNotNull, reason: 'Missing required guide $id');
        final dangerNodes = guide!.diagnosticNodes
            .where((n) => n.isTerminal && n.terminalSeverity == SafetyLevel.danger)
            .toList();
        expect(dangerNodes, isNotEmpty,
            reason: 'Guide $id must include a hard danger terminal node');
        expect(
          dangerNodes.any((n) => (n.terminalSummary ?? '').contains('1122')),
          isTrue,
          reason: 'Guide $id danger node must reference Rescue 1122',
        );
      }

      // Microwave non-heating must enforce danger level and HV capacitor stop.
      final microwave = byId['microwave_runs_not_heating']!;
      expect(microwave.safetyLevel, SafetyLevel.danger);
      expect(
        microwave.safetyWarning.toLowerCase(),
        contains('capacitor'),
      );
    });

    test('error_codes.json has 48 entries with zero dangling linkedGuideId', () {
      final rawGuides = jsonDecode(
        File('assets/data/guides.json').readAsStringSync(),
      ) as List<dynamic>;
      final validGuideIds = rawGuides
          .map((e) => (e as Map<String, dynamic>)['id'] as String)
          .toSet();

      final rawCodes = jsonDecode(
        File('assets/data/error_codes.json').readAsStringSync(),
      ) as List<dynamic>;

      expect(rawCodes.length, 48);

      final codes = rawCodes
          .map((item) => ApplianceErrorCode.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList();

      for (final code in codes) {
        expect(code.code, isNotEmpty);
        expect(code.brand, isNotEmpty);
        expect(code.meaning, isNotEmpty);
        expect(validGuideIds.contains(code.linkedGuideId), isTrue,
            reason: 'Dangling linkedGuideId "${code.linkedGuideId}" on ${code.brand} ${code.code}');
        expect(code.quickChecks, isNotEmpty);
        expect(code.romanUrduKeywords, isNotEmpty);
      }

      // Verify expanded AC code matrix across all 4 Pakistani AC brands.
      const matcher = ErrorCodeMatcher();
      for (final brand in <String>['Gree', 'Haier', 'Dawlance', 'Orient']) {
        for (final code in <String>['E1', 'E5', 'E6', 'F0', 'H6']) {
          final hits = matcher.search(code, codes, brandFilter: brand);
          expect(hits.any((h) => ErrorCodeMatcher.normalizeCode(h.errorCode.code) == code),
              isTrue,
              reason: 'Expected $brand $code in error_codes.json');
        }
      }

      // Verify automatic washing machine fault codes resolve cleanly.
      expect(matcher.search('UE', codes).any((h) => h.errorCode.code == 'UE'), isTrue);
      expect(matcher.search('E3', codes).any((h) => h.errorCode.code == 'E3'), isTrue);
      expect(
        matcher
            .search('E2', codes, brandFilter: 'Haier')
            .any((h) => h.errorCode.linkedGuideId == 'washer_not_draining_coin_trap'),
        isTrue,
      );
    });
  });
}
