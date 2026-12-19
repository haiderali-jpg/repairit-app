import 'diagnostic_node.dart';

/// Represents a real-world AC, UPS, or router LED error code entry.
class ApplianceErrorCode {
  /// Creates an appliance error code record.
  const ApplianceErrorCode({
    required this.code,
    required this.brand,
    required this.applianceType,
    required this.meaning,
    required this.severity,
    required this.linkedGuideId,
    required this.quickChecks,
    required this.romanUrduKeywords,
    required this.isModelDependent,
  });

  /// Display code or LED indicator label (for example, `E6` or `RED LOS`).
  final String code;

  /// Manufacturer or ISP name (for example, `Gree`, `Homage`, `PTCL`).
  final String brand;

  /// Appliance type (for example, `Inverter AC`, `ONT Fiber Router`).
  final String applianceType;

  /// Plain-English explanation of the fault.
  final String meaning;

  /// Risk level badge for the code.
  final SafetyLevel severity;

  /// ID of the matching guide in `guides.json`.
  final String linkedGuideId;

  /// Immediate non-invasive checks before opening a full guide.
  final List<String> quickChecks;

  /// English and Roman Urdu search tags.
  final List<String> romanUrduKeywords;

  /// When true, the UI displays a note that exact meaning varies by model.
  final bool isModelDependent;

  /// Parses an [ApplianceErrorCode] from JSON with defensive defaults.
  factory ApplianceErrorCode.fromJson(Map<String, dynamic> json) {
    return ApplianceErrorCode(
      code: (json['code'] as String?)?.trim() ?? '',
      brand: (json['brand'] as String?)?.trim() ?? '',
      applianceType: (json['applianceType'] as String?)?.trim() ?? '',
      meaning: (json['meaning'] as String?)?.trim() ?? '',
      severity: SafetyLevel.fromString(json['severity'] as String?),
      linkedGuideId: (json['linkedGuideId'] as String?)?.trim() ?? '',
      quickChecks: _stringList(json['quickChecks']),
      romanUrduKeywords: _stringList(json['romanUrduKeywords']),
      isModelDependent: json['isModelDependent'] == true,
    );
  }

  /// Serializes this error code to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'code': code,
      'brand': brand,
      'applianceType': applianceType,
      'meaning': meaning,
      'severity': severity.name,
      'linkedGuideId': linkedGuideId,
      'quickChecks': quickChecks,
      'romanUrduKeywords': romanUrduKeywords,
      'isModelDependent': isModelDependent,
    };
  }

  static List<String> _stringList(Object? raw) {
    if (raw is! List) return const <String>[];
    return raw
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
}
