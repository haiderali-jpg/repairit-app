import 'appliance_error_code.dart';
import 'repair_guide.dart';

/// Structured JSON payload extracted by Gemini or produced by offline Demo Mode.
class AiTriagePayload {
  /// Creates an AI triage payload with [confidence] clamped to `[0.0, 1.0]`.
  AiTriagePayload({
    required this.category,
    required this.brand,
    required this.errorCode,
    required this.symptomSummary,
    required this.safetyHazard,
    required double confidence,
    required this.fallbackSteps,
  }) : confidence = _clampUnit(confidence);

  /// Detected household category string (may be empty if unknown).
  final String category;

  /// Detected appliance brand or ISP (may be empty if unknown).
  final String brand;

  /// Detected error code or LED state (may be empty if none).
  final String errorCode;

  /// Plain-English summary of visible fault or symptom.
  final String symptomSummary;

  /// True if a burning, shock, smoke, wet-panel, or gas hazard is detected.
  final bool safetyHazard;

  /// Model confidence strictly clamped to `[0.0, 1.0]`.
  final double confidence;

  /// Fallback guidance shown only if zero local guides meet the match threshold.
  final List<String> fallbackSteps;

  /// Parses an [AiTriagePayload] from JSON with strict clamping and defaults.
  factory AiTriagePayload.fromJson(Map<String, dynamic> json) {
    final rawConf = json['confidence'];
    final parsedConf = rawConf is num ? rawConf.toDouble() : 0.0;
    final rawSteps = json['fallbackSteps'];
    final steps = rawSteps is List
        ? rawSteps
            .whereType<String>()
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : const <String>[];

    return AiTriagePayload(
      category: (json['category'] as String?)?.trim() ?? '',
      brand: (json['brand'] as String?)?.trim() ?? '',
      errorCode: (json['errorCode'] as String?)?.trim() ?? '',
      symptomSummary: (json['symptomSummary'] as String?)?.trim() ?? '',
      safetyHazard: json['safetyHazard'] == true,
      confidence: parsedConf,
      fallbackSteps: steps,
    );
  }

  /// Serializes this payload to JSON.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'category': category,
      'brand': brand,
      'errorCode': errorCode,
      'symptomSummary': symptomSummary,
      'safetyHazard': safetyHazard,
      'confidence': confidence,
      'fallbackSteps': fallbackSteps,
    };
  }

  static double _clampUnit(double value) {
    if (value.isNaN) return 0.0;
    if (value < 0.0) return 0.0;
    if (value > 1.0) return 1.0;
    return value;
  }
}

/// A single ranked local guide match returned by triage.
class TriageMatch {
  /// Creates a triage match with [score] clamped to `[0.0, 1.0]`.
  TriageMatch({
    required this.guide,
    required double score,
    required this.confidenceLabel,
    required this.matchReason,
    this.matchedErrorCode,
  }) : score = score.isNaN ? 0.0 : score.clamp(0.0, 1.0);

  /// Matched bundled repair guide.
  final RepairGuide guide;

  /// Optional error code record that contributed to this match.
  final ApplianceErrorCode? matchedErrorCode;

  /// Normalized confidence score strictly within `[0.0, 1.0]`.
  final double score;

  /// Short band label (`High match`, `Possible match`, `Weak match`, `No match`).
  final String confidenceLabel;

  /// Plain-English explanation shown under the result card.
  final String matchReason;
}

/// Complete output of offline text triage or hybrid AI + local triage.
class TriageResult {
  /// Creates a triage result.
  const TriageResult({
    required this.matches,
    required this.hardStopDanger,
    required this.dangerTriggerReason,
    required this.unverifiedFallbackSteps,
    required this.aiSummary,
    required this.isFromAi,
  });

  /// Top 1 to 3 ranked local guide matches (empty if none meet threshold).
  final List<TriageMatch> matches;

  /// When true, UI must hide DIY steps and show the Hard Safety Stop gate.
  final bool hardStopDanger;

  /// Human-readable reason explaining why the danger stop triggered.
  final String? dangerTriggerReason;

  /// AI fallback steps shown ONLY when [matches] is empty and not empty here.
  final List<String> unverifiedFallbackSteps;

  /// Optional summary extracted by Gemini or Demo Mode.
  final String? aiSummary;

  /// True if triage ran using an [AiTriagePayload].
  final bool isFromAi;

  /// True when at least one bundled local guide met the match threshold.
  bool get hasLocalMatch => matches.isNotEmpty;
}
