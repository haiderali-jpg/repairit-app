/// Safety constants and English + Roman Urdu hazard keyword detection.
///
/// This module has zero Flutter imports so it can be unit-tested directly
/// with Dart and shared across both the engine and service layers.
abstract final class SafetyConstants {
  /// Pakistan Rescue emergency helpline.
  static const String rescueEmergencyNumber = '1122';

  /// Regional gas emergency helpline (SNGPL / SSGC 24/7).
  ///
  /// Teams should double-check their local city gas office number if different
  /// before final viva submission.
  static const String gasEmergencyNumber = '1199';

  /// Multi-word danger phrases matched case-insensitively as substrings.
  static const List<String> dangerPhrases = <String>[
    'wet panel',
    'wet breaker',
    'geela panel',
    'geela breaker',
    'electric shock',
    'gas leak',
    'gas smell',
    'gas odor',
    'gas odour',
    'gas ki boo',
    'burnt smell',
    'burning smell',
    'burn smell',
    'jalne ki boo',
    'short circuit',
    'hv capacitor',
    'high voltage capacitor',
    'microwave capacitor',
    'refrigerant leak',
    'freon leak',
  ];

  /// Single-word danger tokens matched on word boundaries to prevent false
  /// positives (for example, so "currently" does not trigger "current").
  static const List<String> dangerTokens = <String>[
    'burn',
    'burning',
    'burnt',
    'scorch',
    'scorched',
    'scorching',
    'jalne',
    'jala',
    'jal',
    'smoke',
    'smoking',
    'dhuan',
    'spark',
    'sparking',
    'sparks',
    'chingari',
    'shock',
    'current',
    'karant',
    'hissing',
    'siss',
  ];

  /// Returns the matched danger phrase or token in [input], or null if safe.
  static String? findMatchedDangerKeyword(String input) {
    final normalized = input.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.isEmpty) return null;

    for (final phrase in dangerPhrases) {
      if (normalized.contains(phrase)) {
        return phrase;
      }
    }

    for (final token in dangerTokens) {
      final pattern = RegExp(r'\b' + RegExp.escape(token) + r'\b');
      if (pattern.hasMatch(normalized)) {
        return token;
      }
    }

    // Also catch "leak" paired with "gas" anywhere in the same message.
    if (RegExp(r'\bgas\b').hasMatch(normalized) &&
        RegExp(r'\bleak\w*\b').hasMatch(normalized)) {
      return 'gas leak';
    }

    return null;
  }

  /// Returns true when [input] mentions any English or Roman Urdu danger term.
  static bool containsDangerKeyword(String input) {
    return findMatchedDangerKeyword(input) != null;
  }
}
