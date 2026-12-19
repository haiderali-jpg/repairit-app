/// User answer recorded for a diagnostic decision-tree step.
enum DiagnosticChoice {
  yes,
  no,
  notSure;

  /// Parses a saved choice safely, defaulting to [DiagnosticChoice.notSure].
  static DiagnosticChoice fromString(String? raw) {
    switch (raw?.trim()) {
      case 'yes':
        return DiagnosticChoice.yes;
      case 'no':
        return DiagnosticChoice.no;
      case 'notSure':
      default:
        return DiagnosticChoice.notSure;
    }
  }
}

/// Single step recorded in a diagnostic traversal stack.
class DiagnosticStepRecord {
  /// Creates a traversal record.
  const DiagnosticStepRecord({
    required this.nodeId,
    required this.choice,
  });

  /// Node ID that was answered.
  final String nodeId;

  /// Option selected by the user.
  final DiagnosticChoice choice;

  /// Parses a [DiagnosticStepRecord] from JSON.
  factory DiagnosticStepRecord.fromJson(Map<String, dynamic> json) {
    return DiagnosticStepRecord(
      nodeId: (json['nodeId'] as String?)?.trim() ?? '',
      choice: DiagnosticChoice.fromString(json['choice'] as String?),
    );
  }

  /// Serializes this record to JSON.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'nodeId': nodeId,
      'choice': choice.name,
    };
  }
}

/// Auto-saved snapshot of an in-progress diagnostic decision tree.
class DiagnosticDraft {
  /// Creates a diagnostic draft.
  const DiagnosticDraft({
    required this.guideId,
    required this.currentNodeId,
    required this.history,
    required this.updatedAt,
    this.activeNotSureHint,
  });

  /// Guide being diagnosed.
  final String guideId;

  /// Current active node ID inside the guide's decision tree.
  final String currentNodeId;

  /// Ordered history stack supporting Back navigation after resuming.
  final List<DiagnosticStepRecord> history;

  /// Last displayed "Not sure" hint, if any.
  final String? activeNotSureHint;

  /// Timestamp when this draft was saved.
  final DateTime updatedAt;

  /// Parses a [DiagnosticDraft] from JSON with defensive defaults.
  factory DiagnosticDraft.fromJson(Map<String, dynamic> json) {
    final rawHistory = json['history'];
    final history = <DiagnosticStepRecord>[];
    if (rawHistory is List) {
      for (final item in rawHistory) {
        if (item is Map<String, dynamic>) {
          history.add(DiagnosticStepRecord.fromJson(item));
        } else if (item is Map) {
          history.add(
            DiagnosticStepRecord.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawHint = json['activeNotSureHint'];
    final hint = (rawHint is String && rawHint.trim().isNotEmpty)
        ? rawHint.trim()
        : null;

    return DiagnosticDraft(
      guideId: (json['guideId'] as String?)?.trim() ?? '',
      currentNodeId: (json['currentNodeId'] as String?)?.trim() ?? '',
      history: history,
      activeNotSureHint: hint,
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  /// Serializes this draft to JSON.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'guideId': guideId,
      'currentNodeId': currentNodeId,
      'history': history.map((e) => e.toJson()).toList(),
      if (activeNotSureHint != null) 'activeNotSureHint': activeNotSureHint,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  static DateTime _parseDate(Object? raw) {
    if (raw is String) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) return parsed;
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
