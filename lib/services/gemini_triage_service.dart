import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../engine/engine.dart';

/// Typed failure categories surfaced by [GeminiTriageService].
enum GeminiErrorType {
  invalidApiKey,
  rateLimited,
  serverError,
  timeout,
  offline,
  invalidResponse,
  missingApiKey,
}

/// Structured result of calling Gemini (or bypassing HTTP in Demo Mode).
class GeminiTriageOutcome {
  /// Creates a triage outcome.
  const GeminiTriageOutcome({
    required this.isSuccess,
    this.payload,
    this.errorType,
    this.errorMessage,
    this.bypassedHttp = false,
  });

  /// True when a valid [payload] was parsed from the API response.
  final bool isSuccess;

  /// Extracted AI triage payload on success.
  final AiTriagePayload? payload;

  /// Typed error classification on failure.
  final GeminiErrorType? errorType;

  /// Plain-English message safe to display in the UI.
  final String? errorMessage;

  /// True when Demo Mode skipped the HTTP request completely.
  final bool bypassedHttp;
}

/// Result of running a lightweight API key validation ping.
class ApiKeyTestResult {
  /// Creates an API key test result.
  const ApiKeyTestResult({
    required this.isValid,
    required this.message,
    this.errorType,
  });

  /// True when Gemini accepted the key and returned HTTP 200.
  final bool isValid;

  /// Short user-facing status message.
  final String message;

  /// Failure classification when [isValid] is false.
  final GeminiErrorType? errorType;
}

/// Direct REST client for Gemini 3.8 Flash multimodal household triage.
///
/// Uses `x-goog-api-key` headers, `thinkingLevel: "low"`, omits sampling
/// parameters (`temperature`, `top_p`, `top_k`) and `responseSchema`, applies
/// a 40s timeout, and retries once automatically on HTTP 503.
class GeminiTriageService {
  /// Creates a Gemini REST triage service.
  GeminiTriageService({
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 40),
    this.keyTestTimeout = const Duration(seconds: 15),
    this.retryDelay = const Duration(milliseconds: 800),
    String? buildTimeApiKey,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _buildTimeApiKey =
            buildTimeApiKey ?? const String.fromEnvironment('GEMINI_API_KEY');

  /// Gemini REST endpoint for multimodal content generation.
  static final Uri endpoint = Uri.parse(
    'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash:generateContent',
  );

  /// Exact JSON schema instruction embedded inside the text prompt.
  static const String triagePromptSchema = '''
You are assisting an offline-first Pakistani household appliance troubleshooting app.
Inspect the image and optional user note. Respond with ONLY valid JSON matching this exact shape (no markdown fences, no commentary):
{
  "category": "one of: Cooling & AC, Electrical & UPS, Internet & Routers, Plumbing & Water, Fans & Lighting, Kitchen & Geyser, or Unknown",
  "brand": "detected brand or ISP such as Gree, Haier, Dawlance, Orient, Homage, Inverex, PTCL, StormFiber, Nayatel, or empty string",
  "errorCode": "visible LED code or indicator state such as E6, E01, RED LOS, or empty string",
  "symptomSummary": "concise plain-English description of what is visible",
  "safetyHazard": true or false (true for burning smell, smoke, scorch marks, sparks, exposed wet wiring, swollen battery, or gas leak),
  "confidence": number between 0.0 and 1.0,
  "fallbackSteps": ["up to 4 short cautious non-invasive checks if no local guide matches"]
}
''';

  /// Request timeout for photo triage (default 40 seconds).
  final Duration requestTimeout;

  /// Request timeout for `testApiKey` pings (default 15 seconds).
  final Duration keyTestTimeout;

  /// Backoff delay before the single automatic retry on HTTP 503.
  final Duration retryDelay;

  final http.Client _client;
  final bool _ownsClient;
  final String _buildTimeApiKey;

  /// Resolves the active API key without logging or storing it.
  ///
  /// Priority: Demo Mode bypass -> in-app Settings override -> `--dart-define`.
  String? resolveApiKey({
    required bool demoModeEnabled,
    String? settingsApiKey,
  }) {
    if (demoModeEnabled) return null;

    final override = settingsApiKey?.trim() ?? '';
    if (override.isNotEmpty) return override;

    final buildKey = _buildTimeApiKey.trim();
    if (buildKey.isNotEmpty) return buildKey;

    return null;
  }

  /// Sends an appliance image to Gemini REST for structured field extraction.
  ///
  /// Fully bypasses HTTP when [demoModeEnabled] is true.
  Future<GeminiTriageOutcome> analyzePhoto({
    required Uint8List imageBytes,
    String mimeType = 'image/jpeg',
    String userNote = '',
    required bool demoModeEnabled,
    String? settingsApiKey,
  }) async {
    if (demoModeEnabled) {
      return const GeminiTriageOutcome(
        isSuccess: false,
        bypassedHttp: true,
        errorMessage: 'Demo Mode is active. HTTP request bypassed.',
      );
    }

    final apiKey = resolveApiKey(
      demoModeEnabled: false,
      settingsApiKey: settingsApiKey,
    );
    if (apiKey == null) {
      return const GeminiTriageOutcome(
        isSuccess: false,
        errorType: GeminiErrorType.missingApiKey,
        errorMessage:
            'No Gemini API key configured. Add a key in Settings or run Offline Demo Mode.',
      );
    }

    final noteSection = userNote.trim().isNotEmpty
        ? '\nUser note: ${userNote.trim()}'
        : '';

    final body = jsonEncode(<String, dynamic>{
      'contents': <Map<String, dynamic>>[
        <String, dynamic>{
          'parts': <Map<String, dynamic>>[
            <String, dynamic>{'text': '$triagePromptSchema$noteSection'},
            <String, dynamic>{
              'inlineData': <String, dynamic>{
                'mimeType': mimeType,
                'data': base64Encode(imageBytes),
              },
            },
          ],
        },
      ],
      'generationConfig': <String, dynamic>{
        'responseMimeType': 'application/json',
        'thinkingConfig': <String, dynamic>{
          'thinkingLevel': 'low',
        },
      },
    });

    final responseResult = await _postWithSingle503Retry(
      apiKey: apiKey,
      encodedBody: body,
      timeout: requestTimeout,
    );

    if (responseResult.errorType != null) {
      return GeminiTriageOutcome(
        isSuccess: false,
        errorType: responseResult.errorType,
        errorMessage: responseResult.errorMessage,
      );
    }

    final response = responseResult.response!;
    final parsed = parseGeminiEnvelope(response.body);
    if (parsed == null) {
      return const GeminiTriageOutcome(
        isSuccess: false,
        errorType: GeminiErrorType.invalidResponse,
        errorMessage:
            'Could not parse a valid triage response from Gemini. Try Offline Demo Mode.',
      );
    }

    return GeminiTriageOutcome(
      isSuccess: true,
      payload: parsed,
    );
  }

  /// Convenience hybrid handoff: runs [analyzePhoto] and feeds extracted fields
  /// directly into [DiagnosticEngine.triageFromAi].
  Future<({GeminiTriageOutcome outcome, TriageResult? triageResult})>
      triagePhotoWithEngine({
    required Uint8List imageBytes,
    required List<RepairGuide> guides,
    required List<ApplianceErrorCode> errorCodes,
    required bool demoModeEnabled,
    String? settingsApiKey,
    String userNote = '',
    String mimeType = 'image/jpeg',
    DiagnosticEngine engine = const DiagnosticEngine(),
  }) async {
    final outcome = await analyzePhoto(
      imageBytes: imageBytes,
      mimeType: mimeType,
      userNote: userNote,
      demoModeEnabled: demoModeEnabled,
      settingsApiKey: settingsApiKey,
    );

    if (!outcome.isSuccess || outcome.payload == null) {
      return (outcome: outcome, triageResult: null);
    }

    final triage = engine.triageFromAi(
      outcome.payload!,
      guides,
      errorCodes,
      userNote: userNote,
    );

    return (outcome: outcome, triageResult: triage);
  }

  /// Runs a lightweight ping to verify whether [rawKey] is accepted by Gemini.
  Future<ApiKeyTestResult> testApiKey(String rawKey) async {
    final apiKey = rawKey.trim();
    if (apiKey.isEmpty) {
      return const ApiKeyTestResult(
        isValid: false,
        errorType: GeminiErrorType.missingApiKey,
        message: 'Enter an API key first.',
      );
    }

    final body = jsonEncode(<String, dynamic>{
      'contents': <Map<String, dynamic>>[
        <String, dynamic>{
          'parts': <Map<String, dynamic>>[
            <String, dynamic>{'text': 'Reply with JSON: {"ok": true}'},
          ],
        },
      ],
      'generationConfig': <String, dynamic>{
        'responseMimeType': 'application/json',
        'thinkingConfig': <String, dynamic>{
          'thinkingLevel': 'low',
        },
      },
    });

    final result = await _postWithSingle503Retry(
      apiKey: apiKey,
      encodedBody: body,
      timeout: keyTestTimeout,
    );

    if (result.errorType != null) {
      return ApiKeyTestResult(
        isValid: false,
        errorType: result.errorType,
        message: result.errorMessage ?? 'Key validation failed.',
      );
    }

    return const ApiKeyTestResult(
      isValid: true,
      message: 'API key verified.',
    );
  }

  /// Parses the Gemini REST JSON envelope, skipping `thought: true` parts.
  static AiTriagePayload? parseGeminiEnvelope(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is! Map<String, dynamic>) return null;

      final candidates = decoded['candidates'];
      if (candidates is! List || candidates.isEmpty) return null;

      final first = candidates.first;
      if (first is! Map) return null;
      final content = first['content'];
      if (content is! Map) return null;
      final parts = content['parts'];
      if (parts is! List) return null;

      for (final part in parts) {
        if (part is! Map) continue;
        if (part['thought'] == true) continue;
        final text = part['text'];
        if (text is String && text.trim().isNotEmpty) {
          final parsed = parseModelJsonText(text);
          if (parsed != null) return parsed;
        }
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Strips optional markdown code fences and parses a JSON object into
  /// [AiTriagePayload] with defensive clamping.
  static AiTriagePayload? parseModelJsonText(String rawText) {
    var cleaned = rawText.trim();
    if (cleaned.isEmpty) return null;

    // Strip leading/trailing markdown code fences if present.
    final fenceMatch = RegExp(
      r'```(?:json)?\s*([\s\S]*?)\s*```',
      caseSensitive: false,
    ).firstMatch(cleaned);
    if (fenceMatch != null) {
      cleaned = fenceMatch.group(1)?.trim() ?? '';
    }

    // Attempt direct parse first; fallback to outermost {...} substring.
    Map<String, dynamic>? map = _tryDecodeMap(cleaned);
    if (map == null) {
      final start = cleaned.indexOf('{');
      final end = cleaned.lastIndexOf('}');
      if (start >= 0 && end > start) {
        map = _tryDecodeMap(cleaned.substring(start, end + 1));
      }
    }

    if (map == null) return null;
    return AiTriagePayload.fromJson(map);
  }

  /// Closes the internal [http.Client] if created by this service.
  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }

  Future<
      ({
        http.Response? response,
        GeminiErrorType? errorType,
        String? errorMessage,
      })> _postWithSingle503Retry({
    required String apiKey,
    required String encodedBody,
    required Duration timeout,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'x-goog-api-key': apiKey,
    };

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await _client
            .post(endpoint, headers: headers, body: encodedBody)
            .timeout(timeout);

        if (response.statusCode == 200) {
          return (response: response, errorType: null, errorMessage: null);
        }

        if (response.statusCode == 503 && attempt == 0) {
          if (retryDelay > Duration.zero) {
            await Future<void>.delayed(retryDelay);
          }
          continue;
        }

        return (
          response: null,
          errorType: _errorTypeForStatus(response.statusCode),
          errorMessage: _errorMessageForStatus(response.statusCode),
        );
      } on TimeoutException {
        return (
          response: null,
          errorType: GeminiErrorType.timeout,
          errorMessage: 'Request timed out after ${timeout.inSeconds} seconds.',
        );
      } on SocketException {
        return (
          response: null,
          errorType: GeminiErrorType.offline,
          errorMessage: 'No internet connection. Run Offline Demo Mode instead.',
        );
      } on http.ClientException {
        return (
          response: null,
          errorType: GeminiErrorType.offline,
          errorMessage: 'Network request failed. Run Offline Demo Mode instead.',
        );
      }
    }

    return (
      response: null,
      errorType: GeminiErrorType.serverError,
      errorMessage: 'Gemini service is temporarily unavailable (HTTP 503).',
    );
  }

  static GeminiErrorType _errorTypeForStatus(int statusCode) {
    if (statusCode == 401 || statusCode == 403) {
      return GeminiErrorType.invalidApiKey;
    }
    if (statusCode == 429) {
      return GeminiErrorType.rateLimited;
    }
    return GeminiErrorType.serverError;
  }

  static String _errorMessageForStatus(int statusCode) {
    if (statusCode == 401 || statusCode == 403) {
      return 'Invalid Gemini API key (HTTP $statusCode). Check Settings.';
    }
    if (statusCode == 429) {
      return 'Gemini rate limit reached (HTTP 429). Try again later or use Demo Mode.';
    }
    return 'Gemini service error (HTTP $statusCode). Try Offline Demo Mode.';
  }

  static Map<String, dynamic>? _tryDecodeMap(String jsonText) {
    try {
      final decoded = jsonDecode(jsonText);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return null;
    } on FormatException {
      return null;
    }
  }
}
