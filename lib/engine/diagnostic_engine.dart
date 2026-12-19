import 'dart:math' as math;

import 'error_code_matcher.dart';
import 'models/appliance_error_code.dart';
import 'models/diagnostic_draft.dart';
import 'models/diagnostic_node.dart';
import 'models/repair_guide.dart';
import 'models/triage_models.dart';
import 'safety_constants.dart';

/// Deterministic state machine for stepping through a guide's decision tree.
///
/// Includes a cycle guard and missing-node fallback so malformed trees can
/// never crash or loop infinitely.
class DiagnosticSession {
  DiagnosticSession._({
    required this.guide,
    required DiagnosticNode currentNode,
    required List<DiagnosticStepRecord> history,
    this.activeNotSureHint,
    this.didHitGuardFallback = false,
  })  : _currentNode = currentNode,
        _history = history;

  /// Maximum traversal depth allowed to prevent infinite loops.
  static const int maxDepth = 20;

  /// Active guide whose diagnostic tree is being traversed.
  final RepairGuide guide;

  DiagnosticNode _currentNode;
  final List<DiagnosticStepRecord> _history;

  /// Hint displayed when the user tapped "Not sure" on the previous question.
  String? activeNotSureHint;

  /// True when a missing target node or loop guard forced a safe stop.
  bool didHitGuardFallback;

  /// Starts a fresh session at the first node of [guide].
  factory DiagnosticSession.start(RepairGuide guide) {
    final startNode = guide.diagnosticNodes.isNotEmpty
        ? guide.diagnosticNodes.first
        : _fallbackTerminal('No diagnostic steps available for this guide.');
    return DiagnosticSession._(
      guide: guide,
      currentNode: startNode,
      history: <DiagnosticStepRecord>[],
    );
  }

  /// Restores a session from an auto-saved [draft].
  ///
  /// Falls back cleanly to the root node if the saved node ID no longer exists.
  factory DiagnosticSession.fromDraft(
    DiagnosticDraft draft,
    RepairGuide guide,
  ) {
    final savedNode = guide.nodeById(draft.currentNodeId);
    if (savedNode == null) {
      return DiagnosticSession.start(guide);
    }

    final validHistory = draft.history
        .where((record) => guide.nodeById(record.nodeId) != null)
        .toList();

    return DiagnosticSession._(
      guide: guide,
      currentNode: savedNode,
      history: validHistory,
      activeNotSureHint: draft.activeNotSureHint,
    );
  }

  /// Currently displayed node.
  DiagnosticNode get currentNode => _currentNode;

  /// Immutable snapshot of answers given so far.
  List<DiagnosticStepRecord> get history =>
      List<DiagnosticStepRecord>.unmodifiable(_history);

  /// Whether the user can step backward to a previous question.
  bool get canGoBack => _history.isNotEmpty;

  /// Whether the session has reached a concluding node.
  bool get isTerminal => _currentNode.isTerminal;

  /// Whether the session stopped at a `danger` terminal node.
  bool get isDangerStopped =>
      _currentNode.isTerminal &&
      _currentNode.terminalSeverity == SafetyLevel.danger;

  /// Clamped progress ratio in `[0.0, 1.0]` for the UI progress bar.
  double get progressRatio {
    if (_currentNode.isTerminal) return 1.0;
    final nonTerminalCount = math.max(
      1,
      guide.diagnosticNodes.where((n) => !n.isTerminal).length,
    );
    return ((_history.length + 1) / (nonTerminalCount + 1)).clamp(0.0, 1.0);
  }

  /// Advances using the Yes branch.
  void answerYes() => _advance(DiagnosticChoice.yes);

  /// Advances using the No branch.
  void answerNo() => _advance(DiagnosticChoice.no);

  /// Shows the node's visual check hint and advances cautiously via Not sure.
  void answerNotSure() => _advance(DiagnosticChoice.notSure);

  /// Steps back to the previous node on the stack.
  bool goBack() {
    if (_history.isEmpty) return false;
    final previous = _history.removeLast();
    final target = guide.nodeById(previous.nodeId);
    if (target == null) return false;
    _currentNode = target;
    activeNotSureHint = null;
    didHitGuardFallback = false;
    return true;
  }

  /// Resets traversal back to the root node of [guide].
  void reset() {
    _history.clear();
    activeNotSureHint = null;
    didHitGuardFallback = false;
    _currentNode = guide.diagnosticNodes.isNotEmpty
        ? guide.diagnosticNodes.first
        : _fallbackTerminal('No diagnostic steps available for this guide.');
  }

  /// Exports current progress for auto-saving via storage.
  DiagnosticDraft toDraft({DateTime? now}) {
    return DiagnosticDraft(
      guideId: guide.id,
      currentNodeId: _currentNode.id,
      history: List<DiagnosticStepRecord>.from(_history),
      activeNotSureHint: activeNotSureHint,
      updatedAt: now ?? DateTime.now(),
    );
  }

  void _advance(DiagnosticChoice choice) {
    if (_currentNode.isTerminal) return;

    final nextId = switch (choice) {
      DiagnosticChoice.yes => _currentNode.yesNextNodeId,
      DiagnosticChoice.no => _currentNode.noNextNodeId,
      DiagnosticChoice.notSure =>
        _currentNode.notSureNextNodeId ?? _currentNode.yesNextNodeId,
    };

    final hint = choice == DiagnosticChoice.notSure &&
            _currentNode.notSureHint.isNotEmpty
        ? _currentNode.notSureHint
        : null;

    _history.add(DiagnosticStepRecord(nodeId: _currentNode.id, choice: choice));
    activeNotSureHint = hint;

    // Loop guard: prevent cycles or runaway trees.
    final visited = _history.map((e) => e.nodeId).toSet();
    if (_history.length >= maxDepth ||
        nextId == null ||
        visited.contains(nextId)) {
      didHitGuardFallback = true;
      _currentNode = _fallbackTerminal(
        'Diagnostic path could not continue safely. Review the guide steps carefully or contact a qualified technician.',
      );
      return;
    }

    final nextNode = guide.nodeById(nextId);
    if (nextNode == null) {
      didHitGuardFallback = true;
      _currentNode = _fallbackTerminal(
        'Next diagnostic step was missing. Review the guide steps carefully or contact a qualified technician.',
      );
      return;
    }

    _currentNode = nextNode;
  }

  static DiagnosticNode _fallbackTerminal(String message) {
    return DiagnosticNode(
      id: '_fallback_caution',
      question: '',
      notSureHint: '',
      isTerminal: true,
      terminalSeverity: SafetyLevel.caution,
      terminalSummary: message,
    );
  }
}

/// Offline symptom ranker, hybrid AI handoff, and Hard Safety Override.
class DiagnosticEngine {
  /// Creates a diagnostic engine.
  const DiagnosticEngine({
    ErrorCodeMatcher codeMatcher = const ErrorCodeMatcher(),
  }) : _codeMatcher = codeMatcher;

  /// Minimum score required for a local guide to be surfaced as a match.
  static const double minMatchThreshold = 0.25;

  /// Maximum number of local matches returned by triage.
  static const int maxTriageMatches = 3;

  final ErrorCodeMatcher _codeMatcher;

  /// Maps any normalized score in `[0.0, 1.0]` to a label with zero gaps.
  static String confidenceLabelFor(double rawScore) {
    final score = rawScore.isNaN ? 0.0 : rawScore.clamp(0.0, 1.0);
    if (score >= 0.75) return 'High match';
    if (score >= 0.45) return 'Possible match';
    if (score >= 0.25) return 'Weak match';
    return 'No match';
  }

  /// Creates a fresh [DiagnosticSession] for [guide].
  DiagnosticSession startSession(RepairGuide guide) {
    return DiagnosticSession.start(guide);
  }

  /// Ranks bundled guides against free-text English or Roman Urdu [query].
  TriageResult triageText(
    String query,
    List<RepairGuide> guides,
    List<ApplianceErrorCode> errorCodes,
  ) {
    final matchedKeyword = SafetyConstants.findMatchedDangerKeyword(query);
    final hardStopDanger = matchedKeyword != null;
    final dangerReason = hardStopDanger
        ? 'Safety hazard keyword detected: "$matchedKeyword".'
        : null;

    final matches = _rankMatches(
      queryText: query,
      errorCodeHint: '',
      brandHint: '',
      categoryHint: '',
      guides: guides,
      errorCodes: errorCodes,
    );

    return TriageResult(
      matches: matches,
      hardStopDanger: hardStopDanger,
      dangerTriggerReason: dangerReason,
      unverifiedFallbackSteps: const <String>[],
      aiSummary: null,
      isFromAi: false,
    );
  }

  /// Runs hybrid handoff from an [AiTriagePayload] into the local engine.
  ///
  /// Local danger keywords ALWAYS override AI safety flags so a burning,
  /// shocking, wet-panel, or gas-leak symptom triggers the Hard Safety Stop
  /// even if the AI reports `safetyHazard: false`.
  TriageResult triageFromAi(
    AiTriagePayload aiPayload,
    List<RepairGuide> guides,
    List<ApplianceErrorCode> errorCodes, {
    String userNote = '',
  }) {
    final combinedSafetyText =
        '${aiPayload.symptomSummary} ${aiPayload.errorCode} ${aiPayload.category} $userNote';
    final localDangerKeyword =
        SafetyConstants.findMatchedDangerKeyword(combinedSafetyText);

    final hardStopDanger = aiPayload.safetyHazard || localDangerKeyword != null;
    String? dangerReason;
    if (localDangerKeyword != null) {
      dangerReason =
          'Safety hazard keyword detected: "$localDangerKeyword".';
    } else if (aiPayload.safetyHazard) {
      dangerReason =
          'Potential electrical, fire, or gas hazard flagged during inspection.';
    }

    final queryText =
        '${aiPayload.errorCode} ${aiPayload.brand} ${aiPayload.category} ${aiPayload.symptomSummary} $userNote'
            .trim();

    final matches = _rankMatches(
      queryText: queryText,
      errorCodeHint: aiPayload.errorCode,
      brandHint: aiPayload.brand,
      categoryHint: aiPayload.category,
      guides: guides,
      errorCodes: errorCodes,
    );

    // Only expose AI fallback steps when ZERO local guides meet threshold.
    final fallbackSteps = matches.isEmpty
        ? aiPayload.fallbackSteps
        : const <String>[];

    return TriageResult(
      matches: matches,
      hardStopDanger: hardStopDanger,
      dangerTriggerReason: dangerReason,
      unverifiedFallbackSteps: fallbackSteps,
      aiSummary:
          aiPayload.symptomSummary.isNotEmpty ? aiPayload.symptomSummary : null,
      isFromAi: true,
    );
  }

  List<TriageMatch> _rankMatches({
    required String queryText,
    required String errorCodeHint,
    required String brandHint,
    required String categoryHint,
    required List<RepairGuide> guides,
    required List<ApplianceErrorCode> errorCodes,
  }) {
    final cleanQuery = queryText.trim();
    if (cleanQuery.isEmpty) return const <TriageMatch>[];

    final guideById = <String, RepairGuide>{
      for (final g in guides) g.id: g,
    };

    final scores = <String, double>{};
    final reasons = <String, String>{};
    final linkedCodes = <String, ApplianceErrorCode>{};

    // Pass 1: error code lookup (explicit hint first, then full query text).
    final codeQuery = errorCodeHint.trim().isNotEmpty
        ? errorCodeHint.trim()
        : cleanQuery;
    final codeHits = _codeMatcher.search(
      codeQuery,
      errorCodes,
      brandFilter: brandHint.isNotEmpty ? brandHint : null,
    );
    final effectiveCodeHits = codeHits.isNotEmpty
        ? codeHits
        : _codeMatcher.search(codeQuery, errorCodes);

    for (final hit in effectiveCodeHits) {
      final guide = guideById[hit.errorCode.linkedGuideId];
      if (guide == null) continue;

      final codeScore = (hit.score * 0.96).clamp(0.0, 1.0);
      final isStrongCodeHit =
          errorCodeHint.trim().isNotEmpty || hit.score >= 0.72;
      if (!isStrongCodeHit) continue;

      final existing = scores[guide.id] ?? 0.0;
      if (codeScore > existing) {
        scores[guide.id] = codeScore;
        reasons[guide.id] = hit.matchReason;
        linkedCodes[guide.id] = hit.errorCode;
      }
    }

    // Pass 2: keyword, synonym, title, and category scoring across all guides.
    final rawTokens = cleanQuery
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 2)
        .toList();
    final expandedTokens = ErrorCodeMatcher.expandTokens(rawTokens);

    for (final guide in guides) {
      final titleLower = guide.title.toLowerCase();
      final categoryLower = guide.category.toLowerCase();
      final keywordSet = guide.keywords.map((k) => k.toLowerCase()).toSet();
      final synonymText = guide.synonyms.join(' ').toLowerCase();
      final allText =
          '$titleLower $categoryLower ${keywordSet.join(' ')} $synonymText';
      final allWords = allText
          .split(RegExp(r'[^a-z0-9]+'))
          .where((w) => w.isNotEmpty)
          .toSet();

      var matchedUnits = 0.0;
      final hitTerms = <String>[];

      for (final token in expandedTokens) {
        final isOriginal = rawTokens.contains(token);
        final weight = isOriginal ? 1.0 : 0.75;

        if (titleLower.contains(token) || keywordSet.contains(token)) {
          matchedUnits += weight * 1.2;
          if (hitTerms.length < 2) hitTerms.add(token);
        } else if (synonymText.contains(token) || allWords.contains(token)) {
          matchedUnits += weight * 0.9;
          if (hitTerms.length < 2) hitTerms.add(token);
        } else if (token.length >= 5) {
          for (final word in allWords) {
            if (word.length >= 4 &&
                (word.length - token.length).abs() <= 2 &&
                ErrorCodeMatcher.levenshtein(token, word) <= 2) {
              matchedUnits += weight * 0.7;
              if (hitTerms.length < 2) hitTerms.add(word);
              break;
            }
          }
        }
      }

      if (matchedUnits <= 0.0 &&
          !(categoryHint.isNotEmpty &&
              categoryLower == categoryHint.trim().toLowerCase())) {
        continue;
      }

      final denom = math.max(2.0, rawTokens.length * 1.05);
      var keywordScore = (matchedUnits / denom).clamp(0.0, 0.88);
      if (categoryHint.isNotEmpty &&
          categoryLower == categoryHint.trim().toLowerCase()) {
        keywordScore = (keywordScore + 0.12).clamp(0.0, 0.90);
      }

      final existing = scores[guide.id] ?? 0.0;
      if (keywordScore > existing) {
        scores[guide.id] = keywordScore;
        reasons[guide.id] = hitTerms.isNotEmpty
            ? 'Matched "${hitTerms.join('", "')}" in ${guide.category}'
            : 'Matched category ${guide.category}';
      }
    }

    final ranked = <TriageMatch>[];
    scores.forEach((guideId, rawScore) {
      final score = rawScore.clamp(0.0, 1.0);
      if (score < minMatchThreshold) return;
      final guide = guideById[guideId];
      if (guide == null) return;

      ranked.add(
        TriageMatch(
          guide: guide,
          matchedErrorCode: linkedCodes[guideId],
          score: score,
          confidenceLabel: confidenceLabelFor(score),
          matchReason: reasons[guideId] ?? 'Matched ${guide.category}',
        ),
      );
    });

    ranked.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return a.guide.id.compareTo(b.guide.id);
    });

    if (ranked.length <= maxTriageMatches) return ranked;
    return ranked.sublist(0, maxTriageMatches);
  }
}
