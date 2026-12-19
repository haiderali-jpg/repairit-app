import 'diagnostic_node.dart';
import 'repair_step.dart';

/// Indicates the practical tool and skill level required for a repair guide.
enum SkillTag {
  hostelNoTools('Hostel / No tools'),
  homeDiy('Home DIY'),
  techOnly('Tech only');

  const SkillTag(this.label);

  /// User-facing label rendered in badges and filter chips.
  final String label;

  /// Parses a JSON string safely, defaulting to [SkillTag.homeDiy].
  static SkillTag fromString(String? raw) {
    switch (raw?.trim()) {
      case 'hostelNoTools':
        return SkillTag.hostelNoTools;
      case 'techOnly':
        return SkillTag.techOnly;
      case 'homeDiy':
      default:
        return SkillTag.homeDiy;
    }
  }
}

/// Complete bundled troubleshooting guide for a Pakistani household appliance.
class RepairGuide {
  /// Creates a repair guide.
  const RepairGuide({
    required this.id,
    required this.title,
    required this.category,
    required this.skillTag,
    required this.estimatedMinutes,
    required this.diyCostPkrMin,
    required this.diyCostPkrMax,
    required this.techCostPkrMin,
    required this.techCostPkrMax,
    required this.toolsNeeded,
    required this.safetyLevel,
    required this.safetyWarning,
    required this.keywords,
    required this.synonyms,
    required this.diagnosticNodes,
    required this.repairSteps,
  });

  /// Stable unique slug referenced by error codes, logs, and drafts.
  final String id;

  /// Short sentence-case title.
  final String title;

  /// One of the 6 household appliance categories.
  final String category;

  /// Practical difficulty / tool badge.
  final SkillTag skillTag;

  /// Approximate check or repair duration in minutes.
  final int estimatedMinutes;

  /// Lower bound of DIY parts cost in PKR.
  final int diyCostPkrMin;

  /// Upper bound of DIY parts cost in PKR.
  final int diyCostPkrMax;

  /// Lower bound of technician visit/repair cost in PKR.
  final int techCostPkrMin;

  /// Upper bound of technician visit/repair cost in PKR.
  final int techCostPkrMax;

  /// List of basic tools needed before starting.
  final List<String> toolsNeeded;

  /// Overall risk level for this guide.
  final SafetyLevel safetyLevel;

  /// Concise safety warning shown before DIY steps.
  final String safetyWarning;

  /// Searchable English and Roman Urdu keywords.
  final List<String> keywords;

  /// Alternate symptom phrases used by the triage ranker.
  final List<String> synonyms;

  /// Branching Yes / No / Not sure decision tree nodes.
  final List<DiagnosticNode> diagnosticNodes;

  /// Numbered repair checklist steps.
  final List<RepairStep> repairSteps;

  /// Returns the node with [nodeId], or null if missing.
  DiagnosticNode? nodeById(String nodeId) {
    for (final node in diagnosticNodes) {
      if (node.id == nodeId) return node;
    }
    return null;
  }

  /// Parses a [RepairGuide] from JSON with defensive defaults.
  factory RepairGuide.fromJson(Map<String, dynamic> json) {
    final diyMin = _nonNegInt(json['diyCostPkrMin']);
    final diyMax = _nonNegInt(json['diyCostPkrMax']);
    final techMin = _nonNegInt(json['techCostPkrMin']);
    final techMax = _nonNegInt(json['techCostPkrMax']);

    return RepairGuide(
      id: (json['id'] as String?)?.trim() ?? '',
      title: (json['title'] as String?)?.trim() ?? '',
      category: (json['category'] as String?)?.trim() ?? '',
      skillTag: SkillTag.fromString(json['skillTag'] as String?),
      estimatedMinutes: _nonNegInt(json['estimatedMinutes'], fallback: 10),
      diyCostPkrMin: diyMin <= diyMax ? diyMin : diyMax,
      diyCostPkrMax: diyMin <= diyMax ? diyMax : diyMin,
      techCostPkrMin: techMin <= techMax ? techMin : techMax,
      techCostPkrMax: techMin <= techMax ? techMax : techMin,
      toolsNeeded: _stringList(json['toolsNeeded']),
      safetyLevel: SafetyLevel.fromString(json['safetyLevel'] as String?),
      safetyWarning: (json['safetyWarning'] as String?)?.trim() ?? '',
      keywords: _stringList(json['keywords']),
      synonyms: _stringList(json['synonyms']),
      diagnosticNodes: _objectList(
        json['diagnosticNodes'],
        DiagnosticNode.fromJson,
      ),
      repairSteps: _objectList(json['repairSteps'], RepairStep.fromJson),
    );
  }

  /// Serializes this guide to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'category': category,
      'skillTag': skillTag.name,
      'estimatedMinutes': estimatedMinutes,
      'diyCostPkrMin': diyCostPkrMin,
      'diyCostPkrMax': diyCostPkrMax,
      'techCostPkrMin': techCostPkrMin,
      'techCostPkrMax': techCostPkrMax,
      'toolsNeeded': toolsNeeded,
      'safetyLevel': safetyLevel.name,
      'safetyWarning': safetyWarning,
      'keywords': keywords,
      'synonyms': synonyms,
      'diagnosticNodes': diagnosticNodes.map((n) => n.toJson()).toList(),
      'repairSteps': repairSteps.map((s) => s.toJson()).toList(),
    };
  }

  static int _nonNegInt(Object? raw, {int fallback = 0}) {
    if (raw is num) {
      final value = raw.toInt();
      return value < 0 ? 0 : value;
    }
    return fallback;
  }

  static List<String> _stringList(Object? raw) {
    if (raw is! List) return const <String>[];
    return raw
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  static List<T> _objectList<T>(
    Object? raw,
    T Function(Map<String, dynamic>) parser,
  ) {
    if (raw is! List) return <T>[];
    final items = <T>[];
    for (final entry in raw) {
      if (entry is Map<String, dynamic>) {
        items.add(parser(entry));
      } else if (entry is Map) {
        items.add(parser(Map<String, dynamic>.from(entry)));
      }
    }
    return items;
  }
}
