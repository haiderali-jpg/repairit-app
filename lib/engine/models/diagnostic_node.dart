/// Risk level shared across guides, diagnostic terminal nodes, and error codes.
enum SafetyLevel {
  safe('Safe'),
  caution('Caution'),
  danger('Danger');

  const SafetyLevel(this.label);

  /// Human-readable badge text.
  final String label;

  /// Parses a JSON string safely, defaulting to [SafetyLevel.caution].
  static SafetyLevel fromString(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'safe':
        return SafetyLevel.safe;
      case 'danger':
        return SafetyLevel.danger;
      case 'caution':
      default:
        return SafetyLevel.caution;
    }
  }
}

/// One node in a guide's branching Yes / No / Not sure decision tree.
class DiagnosticNode {
  /// Creates a diagnostic decision-tree node.
  const DiagnosticNode({
    required this.id,
    required this.question,
    required this.notSureHint,
    required this.isTerminal,
    this.terminalSeverity,
    this.terminalSummary,
    this.yesNextNodeId,
    this.noNextNodeId,
    this.notSureNextNodeId,
  });

  /// Unique identifier within its parent guide.
  final String id;

  /// Question shown to the user on non-terminal nodes.
  final String question;

  /// Short, non-invasive visual check hint revealed when tapping "Not sure".
  final String notSureHint;

  /// True when this node concludes the diagnostic flow.
  final bool isTerminal;

  /// Severity badge shown on terminal nodes.
  final SafetyLevel? terminalSeverity;

  /// Summary advice shown on terminal nodes.
  final String? terminalSummary;

  /// Target node ID when the user answers Yes.
  final String? yesNextNodeId;

  /// Target node ID when the user answers No.
  final String? noNextNodeId;

  /// Cautious target node ID when the user answers Not sure.
  final String? notSureNextNodeId;

  /// Parses a [DiagnosticNode] from JSON with defensive defaults.
  factory DiagnosticNode.fromJson(Map<String, dynamic> json) {
    final isTerminal = json['isTerminal'] == true;
    final rawSeverity = json['terminalSeverity'] as String?;

    return DiagnosticNode(
      id: (json['id'] as String?)?.trim() ?? '',
      question: (json['question'] as String?)?.trim() ?? '',
      notSureHint: (json['notSureHint'] as String?)?.trim() ?? '',
      isTerminal: isTerminal,
      terminalSeverity:
          isTerminal ? SafetyLevel.fromString(rawSeverity) : null,
      terminalSummary: (json['terminalSummary'] as String?)?.trim(),
      yesNextNodeId: _nullableTrim(json['yesNextNodeId']),
      noNextNodeId: _nullableTrim(json['noNextNodeId']),
      notSureNextNodeId: _nullableTrim(json['notSureNextNodeId']),
    );
  }

  /// Serializes this node to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'question': question,
      'notSureHint': notSureHint,
      'isTerminal': isTerminal,
      if (terminalSeverity != null) 'terminalSeverity': terminalSeverity!.name,
      if (terminalSummary != null) 'terminalSummary': terminalSummary,
      if (yesNextNodeId != null) 'yesNextNodeId': yesNextNodeId,
      if (noNextNodeId != null) 'noNextNodeId': noNextNodeId,
      if (notSureNextNodeId != null) 'notSureNextNodeId': notSureNextNodeId,
    };
  }

  static String? _nullableTrim(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
