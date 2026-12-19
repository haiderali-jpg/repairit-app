import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/engine/engine.dart';

void main() {
  const sampleGuide = RepairGuide(
    id: 'ceiling_fan_slow_humming',
    title: 'Ceiling fan spinning slowly with low hum',
    category: 'Fans & Lighting',
    skillTag: SkillTag.homeDiy,
    estimatedMinutes: 20,
    diyCostPkrMin: 200,
    diyCostPkrMax: 600,
    techCostPkrMin: 600,
    techCostPkrMax: 1500,
    toolsNeeded: <String>['Ladder'],
    safetyLevel: SafetyLevel.caution,
    safetyWarning: 'Turn off breaker first.',
    keywords: <String>['fan', 'pankha', 'slow', 'humming', 'capacitor'],
    synonyms: <String>['pankha slow chal raha'],
    diagnosticNodes: <DiagnosticNode>[
      DiagnosticNode(
        id: 'n1',
        question: 'Do you smell burning?',
        notSureHint: 'Check for acrid odor without touching the fan.',
        isTerminal: false,
        yesNextNodeId: 'n_danger',
        noNextNodeId: 'n2',
        notSureNextNodeId: 'n_danger',
      ),
      DiagnosticNode(
        id: 'n2',
        question: 'Is dimmer set to max?',
        notSureHint: 'Check the wall dial.',
        isTerminal: false,
        yesNextNodeId: 'n_safe',
        noNextNodeId: 'n_safe',
        notSureNextNodeId: 'n_safe',
      ),
      DiagnosticNode(
        id: 'n_danger',
        question: '',
        notSureHint: '',
        isTerminal: true,
        terminalSeverity: SafetyLevel.danger,
        terminalSummary: 'Burnt motor risk. Stop and call electrician.',
      ),
      DiagnosticNode(
        id: 'n_safe',
        question: '',
        notSureHint: '',
        isTerminal: true,
        terminalSeverity: SafetyLevel.safe,
        terminalSummary: 'Safe to check capacitor.',
      ),
    ],
    repairSteps: <RepairStep>[
      RepairStep(
        stepNumber: 1,
        title: 'Switch off breaker',
        instruction: 'Turn power off.',
      ),
    ],
  );

  const sampleCode = ApplianceErrorCode(
    code: 'E6',
    brand: 'Gree',
    applianceType: 'Inverter AC',
    meaning: 'Communication fault',
    severity: SafetyLevel.caution,
    linkedGuideId: 'ac_indoor_outdoor_comm',
    quickChecks: <String>['Reset breaker'],
    romanUrduKeywords: <String>['ac', 'e6'],
    isModelDependent: false,
  );

  const acGuide = RepairGuide(
    id: 'ac_indoor_outdoor_comm',
    title: 'Inverter AC indoor-outdoor communication error',
    category: 'Cooling & AC',
    skillTag: SkillTag.techOnly,
    estimatedMinutes: 15,
    diyCostPkrMin: 0,
    diyCostPkrMax: 0,
    techCostPkrMin: 2000,
    techCostPkrMax: 6500,
    toolsNeeded: <String>['Flashlight'],
    safetyLevel: SafetyLevel.caution,
    safetyWarning: 'Do not open covers.',
    keywords: <String>['ac', 'e6', 'communication', 'gree'],
    synonyms: <String>['ac error code'],
    diagnosticNodes: <DiagnosticNode>[
      DiagnosticNode(
        id: 'a1',
        question: 'Any smoke?',
        notSureHint: 'Stand back.',
        isTerminal: true,
        terminalSeverity: SafetyLevel.safe,
        terminalSummary: 'Reset AC.',
      ),
    ],
    repairSteps: <RepairStep>[
      RepairStep(
        stepNumber: 1,
        title: 'Reset',
        instruction: 'Wait 5 minutes.',
        timerSeconds: 300,
      ),
    ],
  );

  const engine = DiagnosticEngine();

  group('DiagnosticSession state machine', () {
    test('supports Yes, No, Not sure hint, Go back, and draft roundtrip', () {
      final session = engine.startSession(sampleGuide);
      expect(session.currentNode.id, 'n1');
      expect(session.canGoBack, isFalse);

      session.answerNotSure();
      expect(session.currentNode.id, 'n_danger');
      expect(session.isDangerStopped, isTrue);
      expect(session.activeNotSureHint, 'Check for acrid odor without touching the fan.');

      expect(session.goBack(), isTrue);
      expect(session.currentNode.id, 'n1');
      expect(session.isDangerStopped, isFalse);

      session.answerNo();
      expect(session.currentNode.id, 'n2');

      final draft = session.toDraft(now: DateTime.utc(2026, 12, 19));
      final restored = DiagnosticSession.fromDraft(
        DiagnosticDraft.fromJson(draft.toJson()),
        sampleGuide,
      );
      expect(restored.currentNode.id, 'n2');
      expect(restored.canGoBack, isTrue);

      restored.answerYes();
      expect(restored.isTerminal, isTrue);
      expect(restored.progressRatio, 1.0);
    });

    test('recovers safely from stale draft node ID', () {
      final staleDraft = DiagnosticDraft(
        guideId: sampleGuide.id,
        currentNodeId: 'deleted_node_id',
        history: const <DiagnosticStepRecord>[],
        updatedAt: DateTime.utc(2026, 12, 19),
      );
      final restored = DiagnosticSession.fromDraft(staleDraft, sampleGuide);
      expect(restored.currentNode.id, 'n1');
    });

    test('cycle guard prevents infinite traversal', () {
      const cyclicGuide = RepairGuide(
        id: 'cyclic',
        title: 'Cyclic test',
        category: 'Fans & Lighting',
        skillTag: SkillTag.homeDiy,
        estimatedMinutes: 5,
        diyCostPkrMin: 0,
        diyCostPkrMax: 0,
        techCostPkrMin: 0,
        techCostPkrMax: 0,
        toolsNeeded: <String>[],
        safetyLevel: SafetyLevel.caution,
        safetyWarning: '',
        keywords: <String>[],
        synonyms: <String>[],
        diagnosticNodes: <DiagnosticNode>[
          DiagnosticNode(
            id: 'c1',
            question: 'Q1',
            notSureHint: 'H1',
            isTerminal: false,
            yesNextNodeId: 'c2',
            noNextNodeId: 'c2',
            notSureNextNodeId: 'c2',
          ),
          DiagnosticNode(
            id: 'c2',
            question: 'Q2',
            notSureHint: 'H2',
            isTerminal: false,
            yesNextNodeId: 'c1',
            noNextNodeId: 'c1',
            notSureNextNodeId: 'c1',
          ),
        ],
        repairSteps: <RepairStep>[],
      );

      final session = DiagnosticSession.start(cyclicGuide);
      session.answerYes();
      expect(session.currentNode.id, 'c2');
      session.answerYes();
      expect(session.didHitGuardFallback, isTrue);
      expect(session.isTerminal, isTrue);
      expect(session.currentNode.terminalSeverity, SafetyLevel.caution);
    });
  });

  group('DiagnosticEngine triage & Hard Safety Override', () {
    test('confidenceLabelFor covers [0.0, 1.0] with zero boundary gaps', () {
      expect(DiagnosticEngine.confidenceLabelFor(-0.5), 'No match');
      expect(DiagnosticEngine.confidenceLabelFor(0.0), 'No match');
      expect(DiagnosticEngine.confidenceLabelFor(0.249), 'No match');
      expect(DiagnosticEngine.confidenceLabelFor(0.25), 'Weak match');
      expect(DiagnosticEngine.confidenceLabelFor(0.449), 'Weak match');
      expect(DiagnosticEngine.confidenceLabelFor(0.45), 'Possible match');
      expect(DiagnosticEngine.confidenceLabelFor(0.749), 'Possible match');
      expect(DiagnosticEngine.confidenceLabelFor(0.75), 'High match');
      expect(DiagnosticEngine.confidenceLabelFor(1.0), 'High match');
      expect(DiagnosticEngine.confidenceLabelFor(1.5), 'High match');
    });

    test('local danger keyword overrides AI safetyHazard false', () {
      final payload = AiTriagePayload(
        category: 'Electrical & UPS',
        brand: '',
        errorCode: '',
        symptomSummary: 'Main panel has burnt smell and scorching',
        safetyHazard: false,
        confidence: 0.9,
        fallbackSteps: const <String>['Open panel'],
      );
      final result = engine.triageFromAi(
        payload,
        const <RepairGuide>[sampleGuide, acGuide],
        const <ApplianceErrorCode>[sampleCode],
      );
      expect(result.hardStopDanger, isTrue);
      expect(result.dangerTriggerReason, isNotNull);
    });

    test('word boundary prevents false trigger on "currently"', () {
      expect(
        SafetyConstants.containsDangerKeyword('The fan is currently spinning slow'),
        isFalse,
      );
      expect(
        SafetyConstants.containsDangerKeyword('I felt electric current on the body'),
        isTrue,
      );
    });

    test('matches AC E6 error code and suppresses unverified fallback steps', () {
      final payload = AiTriagePayload(
        category: 'Cooling & AC',
        brand: 'Gree',
        errorCode: 'e-06',
        symptomSummary: 'AC display blinking code',
        safetyHazard: false,
        confidence: 1.4, // clamped to 1.0
        fallbackSteps: const <String>['Unverified step'],
      );
      expect(payload.confidence, 1.0);

      final result = engine.triageFromAi(
        payload,
        const <RepairGuide>[sampleGuide, acGuide],
        const <ApplianceErrorCode>[sampleCode],
      );
      expect(result.hasLocalMatch, isTrue);
      expect(result.matches.first.guide.id, 'ac_indoor_outdoor_comm');
      expect(result.unverifiedFallbackSteps, isEmpty);
      expect(result.matches.first.score, inInclusiveRange(0.0, 1.0));
    });

    test('surfaces unverified AI fallback steps when no local guide matches', () {
      final payload = AiTriagePayload(
        category: 'Unknown',
        brand: 'Acme',
        errorCode: 'Z99',
        symptomSummary: 'Unusual espresso pump rattle',
        safetyHazard: false,
        confidence: 0.6,
        fallbackSteps: const <String>['Unplug espresso unit and consult service center.'],
      );
      final result = engine.triageFromAi(
        payload,
        const <RepairGuide>[sampleGuide, acGuide],
        const <ApplianceErrorCode>[sampleCode],
      );
      expect(result.hasLocalMatch, isFalse);
      expect(result.unverifiedFallbackSteps, hasLength(1));
    });
  });
}
