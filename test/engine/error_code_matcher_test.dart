import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/engine/engine.dart';

void main() {
  const matcher = ErrorCodeMatcher();

  const sampleCodes = <ApplianceErrorCode>[
    ApplianceErrorCode(
      code: 'E6',
      brand: 'Gree',
      applianceType: 'Inverter AC',
      meaning: 'Indoor and outdoor unit communication fault',
      severity: SafetyLevel.caution,
      linkedGuideId: 'ac_indoor_outdoor_comm',
      quickChecks: <String>['Reset breaker'],
      romanUrduKeywords: <String>['ac', 'bijli', 'tar', 'thanda'],
      isModelDependent: false,
    ),
    ApplianceErrorCode(
      code: 'E1',
      brand: 'Gree',
      applianceType: 'Inverter AC',
      meaning: 'System high-pressure protection',
      severity: SafetyLevel.caution,
      linkedGuideId: 'ac_outdoor_not_starting',
      quickChecks: <String>['Check outdoor airflow'],
      romanUrduKeywords: <String>['ac', 'garam'],
      isModelDependent: false,
    ),
    ApplianceErrorCode(
      code: 'F0',
      brand: 'Gree',
      applianceType: 'Inverter AC',
      meaning: 'Low refrigerant protection',
      severity: SafetyLevel.caution,
      linkedGuideId: 'ac_weak_cooling_dirty_filter',
      quickChecks: <String>['Wash filters'],
      romanUrduKeywords: <String>['ac', 'gas', 'thanda'],
      isModelDependent: false,
    ),
    ApplianceErrorCode(
      code: 'E01',
      brand: 'Homage',
      applianceType: 'UPS / Inverter',
      meaning: 'Overload detected on UPS output',
      severity: SafetyLevel.caution,
      linkedGuideId: 'ups_overload_beeping',
      quickChecks: <String>['Reduce load'],
      romanUrduKeywords: <String>['ups', 'overload', 'bijli', 'beep'],
      isModelDependent: false,
    ),
    ApplianceErrorCode(
      code: 'RED LOS',
      brand: 'PTCL',
      applianceType: 'ONT Fiber Router',
      meaning: 'Loss of optical fiber signal',
      severity: SafetyLevel.safe,
      linkedGuideId: 'ont_red_los_blinking',
      quickChecks: <String>['Check fiber cord'],
      romanUrduKeywords: <String>['net', 'wifi', 'router', 'fiber'],
      isModelDependent: false,
    ),
  ];

  group('ErrorCodeMatcher.normalizeCode', () {
    test('normalizes separators and leading zeros before non-zero digits', () {
      expect(ErrorCodeMatcher.normalizeCode('e-6'), 'E6');
      expect(ErrorCodeMatcher.normalizeCode('E 06'), 'E6');
      expect(ErrorCodeMatcher.normalizeCode('e06'), 'E6');
      expect(ErrorCodeMatcher.normalizeCode('F-01'), 'F1');
      expect(ErrorCodeMatcher.normalizeCode('red-los'), 'REDLOS');
    });

    test('preserves zero-ending codes safely', () {
      expect(ErrorCodeMatcher.normalizeCode('E0'), 'E0');
      expect(ErrorCodeMatcher.normalizeCode('F0'), 'F0');
      expect(ErrorCodeMatcher.normalizeCode('P0'), 'P0');
      expect(ErrorCodeMatcher.normalizeCode('E10'), 'E10');
      expect(ErrorCodeMatcher.normalizeCode('E00'), 'E0');
    });
  });

  group('ErrorCodeMatcher.search', () {
    test('exact normalized E6 query does not pollute with E1', () {
      final hits = matcher.search('e-06', sampleCodes);
      expect(hits.length, 1);
      expect(hits.first.errorCode.code, 'E6');
      expect(hits.first.score, 1.0);
    });

    test('bounded Levenshtein matches 1-edit code typo on 3-char code', () {
      final hits = matcher.search('E09', sampleCodes);
      expect(hits.any((h) => h.errorCode.code == 'E01'), isTrue);
      for (final hit in hits) {
        expect(hit.score, inInclusiveRange(0.0, 1.0));
      }
    });

    test('bounded Levenshtein matches 2-edit keyword typo >= 5 chars', () {
      final hits = matcher.search('overlaod', sampleCodes);
      expect(hits, isNotEmpty);
      expect(hits.first.errorCode.code, 'E01');
    });

    test('Roman Urdu synonym expands net to fiber ONT code', () {
      final hits = matcher.search('net', sampleCodes);
      expect(hits.any((h) => h.errorCode.code == 'RED LOS'), isTrue);
    });

    test('brandFilter narrows results case-insensitively', () {
      final hits = matcher.search('', sampleCodes, brandFilter: 'homage');
      expect(hits.length, 1);
      expect(hits.first.errorCode.brand, 'Homage');
    });
  });
}
