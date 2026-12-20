import 'dart:math' as math;

import 'models/appliance_error_code.dart';

/// Scored match returned by [ErrorCodeMatcher.search].
class ErrorCodeMatch {
  /// Creates an error code match with [score] clamped to `[0.0, 1.0]`.
  ErrorCodeMatch({
    required this.errorCode,
    required double score,
    required this.matchReason,
  }) : score = score.isNaN ? 0.0 : score.clamp(0.0, 1.0);

  /// Matching bundled error code entry.
  final ApplianceErrorCode errorCode;

  /// Normalized confidence score strictly within `[0.0, 1.0]`.
  final double score;

  /// Short plain-English explanation for why this code matched.
  final String matchReason;
}

/// Offline error code normalizer, typo-tolerant matcher, and Roman Urdu search.
class ErrorCodeMatcher {
  /// Creates an error code matcher.
  const ErrorCodeMatcher();

  /// English <-> Roman Urdu synonym groups used for offline keyword expansion.
  static const Map<String, List<String>> romanUrduSynonyms =
      <String, List<String>>{
    'pankha': <String>['fan', 'ceiling', 'exhaust', 'blower'],
    'bijli': <String>['electric', 'power', 'breaker', 'voltage', 'wapda', 'ups'],
    'pani': <String>['water', 'leak', 'drip', 'drain', 'pump', 'motor'],
    'nal': <String>['tap', 'faucet', 'sink', 'basin'],
    'tonti': <String>['tap', 'faucet', 'leak'],
    'tanki': <String>['tank', 'overhead', 'float', 'overflow'],
    'tar': <String>['wire', 'cable', 'signal', 'communication'],
    'net': <String>['internet', 'wifi', 'router', 'ont', 'fiber', 'dsl'],
    'wifi': <String>['internet', 'router', 'net', 'signal'],
    'chulha': <String>['stove', 'burner', 'flame', 'gas'],
    'thanda': <String>['cooling', 'cool', 'cold', 'ac', 'fridge'],
    'garam': <String>['hot', 'heat', 'overheat', 'warm', 'geyser'],
    'batti': <String>['light', 'bulb', 'led', 'tube'],
    'awaz': <String>['noise', 'hum', 'humming', 'click', 'beep'],
    'band': <String>['off', 'dead', 'stopped', 'not starting', 'offline'],
    'karant': <String>['current', 'shock'],
    'chingari': <String>['spark', 'sparking'],
    'jalne': <String>['burn', 'burning', 'burnt'],
    'dhuan': <String>['smoke'],
    'machine': <String>['washing', 'washer', 'spin', 'drain'],
    'kapray': <String>['washing', 'washer', 'laundry', 'spin'],
    'barf': <String>['ice', 'icing', 'frost', 'freezer'],
    'dispenser': <String>['water dispenser', 'hot tank', 'cold tank'],
    'stabilizer': <String>['voltage', 'cutoff', 'delay', 'wapda'],
    'fuse': <String>['10a', 'breaker', 'charging', 'mains'],
  };

  /// Normalizes user-entered error codes without breaking `E0`, `F0`, or `E10`.
  ///
  /// Examples:
  /// - `e-6`, `E 06`, `e06` -> `E6`
  /// - `F-01`, `f 001` -> `F1`
  /// - `E0`, `F0`, `P0`, `E00` -> `E0`, `F0`, `P0`, `E0`
  /// - `E10` -> `E10`
  /// - `red-los` -> `REDLOS`
  static String normalizeCode(String raw) {
    final compact = raw.trim().toUpperCase().replaceAll(RegExp(r'[\s\-_]+'), '');
    if (compact.isEmpty) return '';

    // Collapse letter-prefix all-zero suffixes (e.g., E00 -> E0, F0 -> F0).
    final allZeroSuffix = RegExp(r'^([A-Z]+)0+$').firstMatch(compact);
    if (allZeroSuffix != null) {
      return '${allZeroSuffix.group(1)}0';
    }

    // Strip leading zeros before non-zero digits (e.g., E06 -> E6, F01 -> F1).
    final leadingZeros = RegExp(r'^([A-Z]+)0+([1-9][0-9]*)$').firstMatch(compact);
    if (leadingZeros != null) {
      return '${leadingZeros.group(1)}${leadingZeros.group(2)}';
    }

    // Strip leading zeros on purely numeric codes (e.g., 06 -> 6, 00 -> 0).
    if (RegExp(r'^0+$').hasMatch(compact)) {
      return '0';
    }
    final numericLeading = RegExp(r'^0+([1-9][0-9]*)$').firstMatch(compact);
    if (numericLeading != null) {
      return numericLeading.group(1)!;
    }

    return compact;
  }

  /// Computes standard Levenshtein edit distance between [a] and [b].
  static int levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var prev = List<int>.generate(b.length + 1, (i) => i);
    var curr = List<int>.filled(b.length + 1, 0);

    for (var i = 0; i < a.length; i++) {
      curr[0] = i + 1;
      for (var j = 0; j < b.length; j++) {
        final cost = a.codeUnitAt(i) == b.codeUnitAt(j) ? 0 : 1;
        curr[j + 1] = math.min(
          math.min(curr[j] + 1, prev[j + 1] + 1),
          prev[j] + cost,
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }

    return prev[b.length];
  }

  /// Expands raw search tokens with mapped Roman Urdu / English synonyms.
  static Set<String> expandTokens(Iterable<String> rawTokens) {
    final expanded = <String>{};
    for (final token in rawTokens) {
      final clean = token.trim().toLowerCase();
      if (clean.isEmpty) continue;
      expanded.add(clean);

      final direct = romanUrduSynonyms[clean];
      if (direct != null) {
        expanded.addAll(direct);
      }

      // Also match reverse mappings (English -> Roman Urdu).
      romanUrduSynonyms.forEach((roman, engList) {
        if (engList.contains(clean)) {
          expanded.add(roman);
        }
      });
    }
    return expanded;
  }

  /// Searches [codes] by normalized code, brand, meaning, and Roman Urdu words.
  ///
  /// When [query] is blank, returns all entries (filtered by [brandFilter])
  /// with score `1.0`.
  List<ErrorCodeMatch> search(
    String query,
    List<ApplianceErrorCode> codes, {
    String? brandFilter,
  }) {
    final trimmedBrand = brandFilter?.trim().toLowerCase();
    final filtered = (trimmedBrand == null ||
            trimmedBrand.isEmpty ||
            trimmedBrand == 'all')
        ? codes
        : codes
            .where((c) => c.brand.toLowerCase() == trimmedBrand)
            .toList();

    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) {
      return filtered
          .map(
            (c) => ErrorCodeMatch(
              errorCode: c,
              score: 1.0,
              matchReason: '${c.brand} ${c.applianceType}',
            ),
          )
          .toList();
    }

    final normalizedQueryCode = normalizeCode(trimmedQuery);
    final rawTokens = trimmedQuery
        .toLowerCase()
        .split(RegExp(r'[\s,./\-_]+'))
        .where((t) => t.isNotEmpty)
        .toList();
    final expandedTokens = expandTokens(rawTokens);

    final primaryMatches = <ErrorCodeMatch>[];
    final twoCharFuzzyFallback = <ErrorCodeMatch>[];

    for (final entry in filtered) {
      final entryCode = normalizeCode(entry.code);
      final brandLower = entry.brand.toLowerCase();
      final isCodeTokenQuery = rawTokens.length == 1 &&
          normalizedQueryCode.length >= 2 &&
          RegExp(r'^[A-Z0-9]+$').hasMatch(normalizedQueryCode);

      // 1. Exact normalized code match.
      if (normalizedQueryCode.isNotEmpty && entryCode == normalizedQueryCode) {
        primaryMatches.add(
          ErrorCodeMatch(
            errorCode: entry,
            score: 1.0,
            matchReason: 'Exact code match (${entry.brand} ${entry.code})',
          ),
        );
        continue;
      }

      // 2. Substring match on normalized code (or individual tokens).
      var matched = false;
      if (normalizedQueryCode.length >= 2 &&
          entryCode.contains(normalizedQueryCode)) {
        primaryMatches.add(
          ErrorCodeMatch(
            errorCode: entry,
            score: 0.85,
            matchReason: 'Matches code ${entry.code}',
          ),
        );
        matched = true;
      } else {
        for (final token in rawTokens) {
          final normTok = normalizeCode(token);
          if (normTok.length >= 2 &&
              RegExp(r'\d').hasMatch(normTok) &&
              entryCode == normTok) {
            primaryMatches.add(
              ErrorCodeMatch(
                errorCode: entry,
                score: 0.92,
                matchReason: 'Code ${entry.code} found in query',
              ),
            );
            matched = true;
            break;
          }
        }
      }
      if (matched) continue;

      // 3. Bounded Levenshtein <= 1 on normalized codes.
      // For 2-character code queries (like E6), hold 1-edit matches in a
      // fallback list so exact E6 queries never get polluted by E1/E2/E4.
      if (isCodeTokenQuery &&
          (entryCode.length - normalizedQueryCode.length).abs() <= 1) {
        final dist = levenshtein(normalizedQueryCode, entryCode);
        if (dist == 1) {
          final candidate = ErrorCodeMatch(
            errorCode: entry,
            score: normalizedQueryCode.length >= 3 ? 0.72 : 0.55,
            matchReason: 'Close code spelling to ${entry.code}',
          );
          if (normalizedQueryCode.length >= 3) {
            primaryMatches.add(candidate);
          } else {
            twoCharFuzzyFallback.add(candidate);
          }
          continue;
        }
      }

      // 4. Keyword, brand, meaning, and Roman Urdu synonym scoring.
      final haystackText = <String>[
        entry.code,
        entry.brand,
        entry.applianceType,
        entry.meaning,
        ...entry.romanUrduKeywords,
      ].join(' ').toLowerCase();

      final haystackWords = haystackText
          .split(RegExp(r'[^a-z0-9]+'))
          .where((w) => w.isNotEmpty)
          .toSet();

      var hitCount = 0;
      String? bestHit;
      for (final token in expandedTokens) {
        if (haystackWords.contains(token) ||
            (token.length >= 3 && haystackText.contains(token))) {
          hitCount++;
          bestHit ??= token;
          continue;
        }

        // Bounded Levenshtein <= 2 on keywords >= 5 chars.
        if (token.length >= 5) {
          for (final word in haystackWords) {
            if (word.length >= 4 &&
                (word.length - token.length).abs() <= 2 &&
                levenshtein(token, word) <= 2) {
              hitCount++;
              bestHit ??= word;
              break;
            }
          }
        }
      }

      if (hitCount > 0) {
        final brandBonus =
            rawTokens.any((t) => brandLower == t || brandLower.contains(t))
                ? 0.15
                : 0.0;
        final baseScore = 0.35 + (hitCount / math.max(1, rawTokens.length)) * 0.35;
        final score = (baseScore + brandBonus).clamp(0.0, 0.80);
        primaryMatches.add(
          ErrorCodeMatch(
            errorCode: entry,
            score: score,
            matchReason: bestHit != null
                ? 'Matched keyword "$bestHit" (${entry.brand})'
                : 'Matched ${entry.brand} ${entry.code}',
          ),
        );
      }
    }

    final results = primaryMatches.isNotEmpty
        ? primaryMatches
        : twoCharFuzzyFallback;

    results.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final byBrand = a.errorCode.brand.compareTo(b.errorCode.brand);
      if (byBrand != 0) return byBrand;
      return a.errorCode.code.compareTo(b.errorCode.code);
    });

    return results;
  }
}
