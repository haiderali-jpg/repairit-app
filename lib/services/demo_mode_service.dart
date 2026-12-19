import '../engine/engine.dart';

/// Deterministic offline scenario used for live vivas and zero-key testing.
class DemoScenario {
  /// Creates a demo scenario definition.
  const DemoScenario({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.payload,
    required this.userNote,
  });

  /// Stable scenario identifier.
  final String id;

  /// Short title shown in the scenario picker.
  final String title;

  /// Concise description of what this scenario demonstrates.
  final String subtitle;

  /// Household category label.
  final String category;

  /// Deterministic structured triage payload passed into [DiagnosticEngine].
  final AiTriagePayload payload;

  /// Simulated user note bundled with the scenario.
  final String userNote;
}

/// Provides 4 deterministic offline triage cases requiring zero network access.
class DemoModeService {
  /// Creates a demo mode service.
  const DemoModeService();

  /// Returns all 4 built-in offline demo scenarios.
  List<DemoScenario> get scenarios => <DemoScenario>[
        DemoScenario(
          id: 'demo_ac_e6',
          title: 'Gree AC showing E6',
          subtitle: 'Indoor display error code matched to local guide',
          category: 'Cooling & AC',
          userNote: 'Gree inverter AC stopped cooling and blinks E6',
          payload: AiTriagePayload(
            category: 'Cooling & AC',
            brand: 'Gree',
            errorCode: 'E6',
            symptomSummary:
                'Indoor split AC LED display shows E6 communication fault.',
            safetyHazard: false,
            confidence: 0.94,
            fallbackSteps: const <String>[],
          ),
        ),
        DemoScenario(
          id: 'demo_fan_slow',
          title: 'Ceiling fan spinning slowly',
          subtitle: 'Low hum capacitor symptom routed to local tree',
          category: 'Fans & Lighting',
          userNote: 'Pankha humming softly and spinning very slow on WAPDA',
          payload: AiTriagePayload(
            category: 'Fans & Lighting',
            brand: '',
            errorCode: '',
            symptomSummary:
                'Ceiling fan rotates slowly at full dimmer speed with a low hum.',
            safetyHazard: false,
            confidence: 0.86,
            fallbackSteps: const <String>[],
          ),
        ),
        DemoScenario(
          id: 'demo_ont_los',
          title: 'ONT blinking red LOS light',
          subtitle: 'Offline fiber router triage for StormFiber / PTCL',
          category: 'Internet & Routers',
          userNote: 'No internet and router LOS light is blinking red',
          payload: AiTriagePayload(
            category: 'Internet & Routers',
            brand: 'StormFiber',
            errorCode: 'LOS RED',
            symptomSummary:
                'Fiber ONT optical port indicator is blinking red LOS.',
            safetyHazard: false,
            confidence: 0.93,
            fallbackSteps: const <String>[],
          ),
        ),
        DemoScenario(
          id: 'demo_db_burnt',
          title: 'Main DB breaker burnt smell',
          subtitle: 'Triggers red Hard Safety Stop and tap-to-call gate',
          category: 'Electrical & UPS',
          userNote: 'DB box smells burnt with dark scorching around MCB',
          payload: AiTriagePayload(
            category: 'Electrical & UPS',
            brand: '',
            errorCode: '',
            symptomSummary:
                'Main DB breaker panel shows scorching and strong burnt smell.',
            safetyHazard: true,
            confidence: 0.96,
            fallbackSteps: const <String>[],
          ),
        ),
      ];

  /// Looks up a demo scenario by [id], or returns null if unknown.
  DemoScenario? byId(String id) {
    for (final scenario in scenarios) {
      if (scenario.id == id) return scenario;
    }
    return null;
  }

  /// Runs a deterministic demo scenario through [DiagnosticEngine].
  TriageResult runScenario(
    String id,
    List<RepairGuide> guides,
    List<ApplianceErrorCode> errorCodes, {
    DiagnosticEngine engine = const DiagnosticEngine(),
  }) {
    final scenario = byId(id);
    if (scenario == null) {
      throw ArgumentError.value(id, 'id', 'Unknown demo scenario ID.');
    }

    return engine.triageFromAi(
      scenario.payload,
      guides,
      errorCodes,
      userNote: scenario.userNote,
    );
  }
}
