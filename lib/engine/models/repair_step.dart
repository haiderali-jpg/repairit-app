/// Represents a single numbered repair step inside a [RepairGuide].
///
/// Optional [timerSeconds] powers wait steps (for example, waiting 5 minutes
/// before restarting an AC compressor or UPS).
class RepairStep {
  /// Creates a repair step.
  const RepairStep({
    required this.stepNumber,
    required this.title,
    required this.instruction,
    this.timerSeconds,
  });

  /// 1-based position of this step in the checklist.
  final int stepNumber;

  /// Short action-oriented heading.
  final String title;

  /// Plain-English instruction for the user.
  final String instruction;

  /// Optional countdown wait duration in seconds, or null if no timer applies.
  final int? timerSeconds;

  /// Whether this step includes a valid positive wait timer.
  bool get hasTimer => timerSeconds != null && timerSeconds! > 0;

  /// Parses a [RepairStep] from JSON with defensive defaults.
  factory RepairStep.fromJson(Map<String, dynamic> json) {
    final rawStep = json['stepNumber'];
    final rawTimer = json['timerSeconds'];
    final parsedTimer = rawTimer is num ? rawTimer.toInt() : null;

    return RepairStep(
      stepNumber: rawStep is num ? rawStep.toInt() : 1,
      title: (json['title'] as String?)?.trim() ?? '',
      instruction: (json['instruction'] as String?)?.trim() ?? '',
      timerSeconds: (parsedTimer != null && parsedTimer > 0)
          ? parsedTimer
          : null,
    );
  }

  /// Serializes this step to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'stepNumber': stepNumber,
      'title': title,
      'instruction': instruction,
      if (timerSeconds != null) 'timerSeconds': timerSeconds,
    };
  }
}
