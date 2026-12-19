/// Outcome status for a saved repair log entry.
enum RepairLogStatus {
  inProgress('In progress'),
  fixedDiy('Fixed DIY'),
  calledTech('Called tech');

  const RepairLogStatus(this.label);

  /// User-facing status badge label.
  final String label;

  /// Parses a status string safely, defaulting to [RepairLogStatus.inProgress].
  static RepairLogStatus fromString(String? raw) {
    switch (raw?.trim()) {
      case 'fixedDiy':
        return RepairLogStatus.fixedDiy;
      case 'calledTech':
        return RepairLogStatus.calledTech;
      case 'inProgress':
      default:
        return RepairLogStatus.inProgress;
    }
  }
}

/// Persistent log item recording a user's repair progress and outcome.
class RepairLogEntry {
  /// Creates a repair log entry.
  const RepairLogEntry({
    required this.id,
    required this.guideId,
    required this.guideTitle,
    required this.category,
    required this.status,
    required this.tickedSteps,
    required this.notes,
    required this.savedAt,
    this.thumbnailPath,
  });

  /// Unique entry ID.
  final String id;

  /// Linked [RepairGuide.id].
  final String guideId;

  /// Snapshot of guide title so history remains readable even if assets change.
  final String guideTitle;

  /// Snapshot of appliance category.
  final String category;

  /// Current repair outcome status.
  final RepairLogStatus status;

  /// 1-based step numbers completed by the user.
  final List<int> tickedSteps;

  /// Optional user notes (symptoms, technician quote, part purchased).
  final String notes;

  /// Optional local thumbnail file path inside app documents storage.
  final String? thumbnailPath;

  /// Last save timestamp.
  final DateTime savedAt;

  /// Creates an updated copy preserving unchanged fields.
  RepairLogEntry copyWith({
    String? id,
    String? guideId,
    String? guideTitle,
    String? category,
    RepairLogStatus? status,
    List<int>? tickedSteps,
    String? notes,
    String? thumbnailPath,
    bool clearThumbnail = false,
    DateTime? savedAt,
  }) {
    return RepairLogEntry(
      id: id ?? this.id,
      guideId: guideId ?? this.guideId,
      guideTitle: guideTitle ?? this.guideTitle,
      category: category ?? this.category,
      status: status ?? this.status,
      tickedSteps: tickedSteps ?? this.tickedSteps,
      notes: notes ?? this.notes,
      thumbnailPath:
          clearThumbnail ? null : (thumbnailPath ?? this.thumbnailPath),
      savedAt: savedAt ?? this.savedAt,
    );
  }

  /// Parses a [RepairLogEntry] from JSON with defensive defaults.
  factory RepairLogEntry.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['tickedSteps'];
    final steps = rawSteps is List
        ? rawSteps
            .whereType<num>()
            .map((e) => e.toInt())
            .where((e) => e > 0)
            .toSet()
            .toList()
        : <int>[];
    steps.sort();

    final rawThumb = json['thumbnailPath'];
    final thumb = (rawThumb is String && rawThumb.trim().isNotEmpty)
        ? rawThumb.trim()
        : null;

    return RepairLogEntry(
      id: (json['id'] as String?)?.trim() ?? '',
      guideId: (json['guideId'] as String?)?.trim() ?? '',
      guideTitle: (json['guideTitle'] as String?)?.trim() ?? '',
      category: (json['category'] as String?)?.trim() ?? '',
      status: RepairLogStatus.fromString(json['status'] as String?),
      tickedSteps: steps,
      notes: (json['notes'] as String?)?.trim() ?? '',
      thumbnailPath: thumb,
      savedAt: _parseDate(json['savedAt']),
    );
  }

  /// Serializes this entry to JSON.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'guideId': guideId,
      'guideTitle': guideTitle,
      'category': category,
      'status': status.name,
      'tickedSteps': tickedSteps,
      'notes': notes,
      if (thumbnailPath != null) 'thumbnailPath': thumbnailPath,
      'savedAt': savedAt.toIso8601String(),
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
