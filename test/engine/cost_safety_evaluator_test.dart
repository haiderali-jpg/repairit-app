import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/engine/engine.dart';

void main() {
  const evaluator = CostSafetyEvaluator();

  const fanGuide = RepairGuide(
    id: 'fan',
    title: 'Ceiling fan slow',
    category: 'Fans & Lighting',
    skillTag: SkillTag.homeDiy,
    estimatedMinutes: 20,
    diyCostPkrMin: 200,
    diyCostPkrMax: 600,
    techCostPkrMin: 600,
    techCostPkrMax: 1500,
    toolsNeeded: <String>['Ladder'],
    safetyLevel: SafetyLevel.caution,
    safetyWarning: 'Turn off breaker.',
    keywords: <String>['fan'],
    synonyms: <String>[],
    diagnosticNodes: <DiagnosticNode>[],
    repairSteps: <RepairStep>[],
  );

  const invertedGuide = RepairGuide(
    id: 'inverted',
    title: 'Expensive DIY part',
    category: 'Kitchen & Geyser',
    skillTag: SkillTag.techOnly,
    estimatedMinutes: 15,
    diyCostPkrMin: 3000,
    diyCostPkrMax: 3500,
    techCostPkrMin: 1000,
    techCostPkrMax: 1500,
    toolsNeeded: <String>[],
    safetyLevel: SafetyLevel.danger,
    safetyWarning: 'Do not attempt DIY.',
    keywords: <String>[],
    synonyms: <String>[],
    diagnosticNodes: <DiagnosticNode>[],
    repairSteps: <RepairStep>[],
  );

  group('CostSafetyEvaluator.formatPkrRange', () {
    test('handles zero, equal, normal, inverted, and negative bounds without date label', () {
      expect(CostSafetyEvaluator.formatPkrRange(0, 0), 'PKR 0');
      expect(CostSafetyEvaluator.formatPkrRange(1500, 1500), 'PKR 1,500');
      expect(CostSafetyEvaluator.formatPkrRange(500, 1500), 'PKR 500–1,500');
      expect(CostSafetyEvaluator.formatPkrRange(2500, 1000), 'PKR 1,000–2,500');
      expect(CostSafetyEvaluator.formatPkrRange(-200, 400), 'PKR 0–400');

      final formatted = CostSafetyEvaluator.formatPkrRange(200, 600);
      expect(formatted.contains('2026'), isFalse);
      expect(formatted.contains('Approx'), isFalse);
    });
  });

  group('CostSafetyEvaluator.calculateSavings', () {
    test('sums midpoint savings only for fixedDiy entries and clamps negative to 0', () {
      final entries = <RepairLogEntry>[
        RepairLogEntry(
          id: '1',
          guideId: 'fan',
          guideTitle: 'Ceiling fan slow',
          category: 'Fans & Lighting',
          status: RepairLogStatus.fixedDiy,
          tickedSteps: const <int>[1, 2],
          notes: '',
          savedAt: DateTime.utc(2026, 12, 19),
        ),
        RepairLogEntry(
          id: '2',
          guideId: 'inverted',
          guideTitle: 'Expensive DIY part',
          category: 'Kitchen & Geyser',
          status: RepairLogStatus.fixedDiy,
          tickedSteps: const <int>[],
          notes: '',
          savedAt: DateTime.utc(2026, 12, 19),
        ),
        RepairLogEntry(
          id: '3',
          guideId: 'fan',
          guideTitle: 'Ceiling fan slow',
          category: 'Fans & Lighting',
          status: RepairLogStatus.calledTech,
          tickedSteps: const <int>[],
          notes: '',
          savedAt: DateTime.utc(2026, 12, 19),
        ),
        RepairLogEntry(
          id: '4',
          guideId: 'missing',
          guideTitle: 'Removed guide',
          category: 'Plumbing & Water',
          status: RepairLogStatus.inProgress,
          tickedSteps: const <int>[1],
          notes: '',
          savedAt: DateTime.utc(2026, 12, 19),
        ),
      ];

      // fan: techMid (1050) - diyMid (400) = 650
      // inverted: techMid (1250) - diyMid (3250) -> clamped to 0
      final summary = evaluator.calculateSavings(
        entries,
        const <RepairGuide>[fanGuide, invertedGuide],
      );
      expect(summary.totalSavedPkr, 650);
      expect(summary.fixedDiyCount, 2);
      expect(summary.calledTechCount, 1);
      expect(summary.inProgressCount, 1);
    });
  });

  group('CostSafetyEvaluator.buildTechnicianSummary', () {
    test('produces plain-text summary with emergency numbers when danger stopped', () {
      final text = evaluator.buildTechnicianSummary(
        guide: invertedGuide,
        brand: 'Gree',
        errorCode: 'E6',
        symptom: 'Burnt smell',
        completedChecks: const <String>['Switched off main breaker'],
        isDangerStopped: true,
        notes: 'DB panel warm',
      );
      expect(text, contains('RepairIt Fault Summary'));
      expect(text, contains('Gree E6'));
      expect(text, contains('1122'));
      expect(text, contains('1199'));
      expect(text, contains('PKR 3,000–3,500'));
      expect(text, contains('Switched off main breaker'));
      expect(text, contains('DB panel warm'));
    });
  });
}
