import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:repairit/engine/engine.dart';
import 'package:repairit/services/services.dart';

void main() {
  final sampleImage = Uint8List.fromList(<int>[137, 80, 78, 71]);

  String wrapEnvelope(List<Map<String, dynamic>> parts) {
    return jsonEncode(<String, dynamic>{
      'candidates': <Map<String, dynamic>>[
        <String, dynamic>{
          'content': <String, dynamic>{'parts': parts},
        },
      ],
    });
  }

  group('GeminiTriageService request contract & key priority', () {
    test('sends x-goog-api-key, thinkingLevel low, and omits banned fields', () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          wrapEnvelope(<Map<String, dynamic>>[
            <String, dynamic>{
              'text': jsonEncode(<String, dynamic>{
                'category': 'Cooling & AC',
                'brand': 'Gree',
                'errorCode': 'E6',
                'symptomSummary': 'AC showing E6 code',
                'safetyHazard': false,
                'confidence': 1.8, // must clamp to 1.0
                'fallbackSteps': <String>['Check breaker'],
              }),
            },
          ]),
          200,
        );
      });

      final service = GeminiTriageService(
        client: client,
        buildTimeApiKey: 'build-key-placeholder',
        retryDelay: Duration.zero,
      );

      final outcome = await service.analyzePhoto(
        imageBytes: sampleImage,
        demoModeEnabled: false,
        settingsApiKey: 'settings-key-placeholder',
      );

      expect(outcome.isSuccess, isTrue);
      expect(outcome.payload?.confidence, 1.0);
      expect(capturedRequest.url, GeminiTriageService.endpoint);
      expect(capturedRequest.headers['x-goog-api-key'], 'settings-key-placeholder');

      final body = jsonDecode(capturedRequest.body) as Map<String, dynamic>;
      final genConfig = body['generationConfig'] as Map<String, dynamic>;
      final thinking = genConfig['thinkingConfig'] as Map<String, dynamic>;

      expect(genConfig['responseMimeType'], 'application/json');
      expect(thinking['thinkingLevel'], 'low');
      expect(genConfig.containsKey('temperature'), isFalse);
      expect(genConfig.containsKey('top_p'), isFalse);
      expect(genConfig.containsKey('topP'), isFalse);
      expect(genConfig.containsKey('top_k'), isFalse);
      expect(genConfig.containsKey('topK'), isFalse);
      expect(genConfig.containsKey('responseSchema'), isFalse);
    });

    test('resolves key priority: demo bypass -> settings -> dart-define -> null', () {
      final service = GeminiTriageService(
        client: MockClient((_) async => http.Response('', 500)),
        buildTimeApiKey: 'build-only-key',
      );

      expect(
        service.resolveApiKey(demoModeEnabled: true, settingsApiKey: 'user-key'),
        isNull,
      );
      expect(
        service.resolveApiKey(demoModeEnabled: false, settingsApiKey: 'user-key'),
        'user-key',
      );
      expect(
        service.resolveApiKey(demoModeEnabled: false, settingsApiKey: '   '),
        'build-only-key',
      );

      final noKeyService = GeminiTriageService(
        client: MockClient((_) async => http.Response('', 500)),
        buildTimeApiKey: '',
      );
      expect(
        noKeyService.resolveApiKey(demoModeEnabled: false, settingsApiKey: ''),
        isNull,
      );
    });

    test('bypasses HTTP completely when Demo Mode is ON', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response('{}', 200);
      });

      final service = GeminiTriageService(
        client: client,
        buildTimeApiKey: 'build-key-placeholder',
      );
      final outcome = await service.analyzePhoto(
        imageBytes: sampleImage,
        demoModeEnabled: true,
        settingsApiKey: 'settings-key-placeholder',
      );

      expect(calls, 0);
      expect(outcome.isSuccess, isFalse);
      expect(outcome.bypassedHttp, isTrue);
    });
  });

  group('GeminiTriageService parsing & error handling', () {
    test('strips markdown fences and skips thought: true parts', () async {
      final fenced = '```json\n'
          '{"category":"Internet & Routers","brand":"PTCL","errorCode":"RED LOS",'
          '"symptomSummary":"Red LOS blinking","safetyHazard":false,"confidence":-0.3,'
          '"fallbackSteps":[]}\n```';

      final client = MockClient((_) async {
        return http.Response(
          wrapEnvelope(<Map<String, dynamic>>[
            <String, dynamic>{'thought': true, 'text': 'internal reasoning'},
            <String, dynamic>{'text': fenced},
          ]),
          200,
        );
      });

      final service = GeminiTriageService(
        client: client,
        buildTimeApiKey: 'test-key-placeholder',
      );
      final outcome = await service.analyzePhoto(
        imageBytes: sampleImage,
        demoModeEnabled: false,
      );

      expect(outcome.isSuccess, isTrue);
      expect(outcome.payload?.brand, 'PTCL');
      expect(outcome.payload?.errorCode, 'RED LOS');
      expect(outcome.payload?.confidence, 0.0);
    });

    test('returns invalidResponse on malformed JSON body', () async {
      final client = MockClient((_) async {
        return http.Response(
          wrapEnvelope(<Map<String, dynamic>>[
            <String, dynamic>{'text': 'Sorry, I cannot determine that.'},
          ]),
          200,
        );
      });

      final service = GeminiTriageService(
        client: client,
        buildTimeApiKey: 'test-key-placeholder',
      );
      final outcome = await service.analyzePhoto(
        imageBytes: sampleImage,
        demoModeEnabled: false,
      );

      expect(outcome.isSuccess, isFalse);
      expect(outcome.errorType, GeminiErrorType.invalidResponse);
    });

    test('retries once on HTTP 503 and succeeds on second attempt', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        if (calls == 1) return http.Response('Service Unavailable', 503);
        return http.Response(
          wrapEnvelope(<Map<String, dynamic>>[
            <String, dynamic>{
              'text': '{"category":"Fans & Lighting","brand":"","errorCode":"",'
                  '"symptomSummary":"Slow fan","safetyHazard":false,"confidence":0.8,'
                  '"fallbackSteps":[]}',
            },
          ]),
          200,
        );
      });

      final service = GeminiTriageService(
        client: client,
        buildTimeApiKey: 'test-key-placeholder',
        retryDelay: Duration.zero,
      );
      final outcome = await service.analyzePhoto(
        imageBytes: sampleImage,
        demoModeEnabled: false,
      );

      expect(calls, 2);
      expect(outcome.isSuccess, isTrue);
    });

    test('fails with serverError after two consecutive HTTP 503 responses', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response('Unavailable', 503);
      });

      final service = GeminiTriageService(
        client: client,
        buildTimeApiKey: 'test-key-placeholder',
        retryDelay: Duration.zero,
      );
      final outcome = await service.analyzePhoto(
        imageBytes: sampleImage,
        demoModeEnabled: false,
      );

      expect(calls, 2);
      expect(outcome.errorType, GeminiErrorType.serverError);
    });

    test('maps 401, 403, 429, timeout, and SocketException to typed errors', () async {
      Future<GeminiTriageOutcome> runWithHandler(
        Future<http.Response> Function(http.Request) handler, {
        Duration timeout = const Duration(seconds: 40),
      }) {
        final service = GeminiTriageService(
          client: MockClient(handler),
          buildTimeApiKey: 'test-key-placeholder',
          requestTimeout: timeout,
          retryDelay: Duration.zero,
        );
        return service.analyzePhoto(
          imageBytes: sampleImage,
          demoModeEnabled: false,
        );
      }

      expect(
        (await runWithHandler((_) async => http.Response('', 401))).errorType,
        GeminiErrorType.invalidApiKey,
      );
      expect(
        (await runWithHandler((_) async => http.Response('', 403))).errorType,
        GeminiErrorType.invalidApiKey,
      );
      expect(
        (await runWithHandler((_) async => http.Response('', 429))).errorType,
        GeminiErrorType.rateLimited,
      );
      expect(
        (await runWithHandler(
          (_) async {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            return http.Response('', 200);
          },
          timeout: const Duration(milliseconds: 10),
        ))
            .errorType,
        GeminiErrorType.timeout,
      );
      expect(
        (await runWithHandler((_) async {
          throw const SocketException('No internet');
        }))
            .errorType,
        GeminiErrorType.offline,
      );
    });

    test('testApiKey returns pass on 200 and fail on 401 or blank key', () async {
      final okService = GeminiTriageService(
        client: MockClient((_) async => http.Response('{"ok":true}', 200)),
        retryDelay: Duration.zero,
      );
      final okResult = await okService.testApiKey('valid-placeholder');
      expect(okResult.isValid, isTrue);

      final blankResult = await okService.testApiKey('   ');
      expect(blankResult.isValid, isFalse);
      expect(blankResult.errorType, GeminiErrorType.missingApiKey);

      final badService = GeminiTriageService(
        client: MockClient((_) async => http.Response('', 401)),
        retryDelay: Duration.zero,
      );
      final badResult = await badService.testApiKey('bad-placeholder');
      expect(badResult.isValid, isFalse);
      expect(badResult.errorType, GeminiErrorType.invalidApiKey);
    });
  });

  group('DemoModeService scenarios', () {
    test('provides 4 deterministic scenarios and danger scenario triggers hard stop', () {
      const demo = DemoModeService();
      expect(demo.scenarios.length, 4);

      final guides = <RepairGuide>[
        const RepairGuide(
          id: 'ac_indoor_outdoor_comm',
          title: 'Inverter AC indoor-outdoor communication error',
          category: 'Cooling & AC',
          skillTag: SkillTag.techOnly,
          estimatedMinutes: 15,
          diyCostPkrMin: 0,
          diyCostPkrMax: 0,
          techCostPkrMin: 2000,
          techCostPkrMax: 6500,
          toolsNeeded: <String>[],
          safetyLevel: SafetyLevel.caution,
          safetyWarning: '',
          keywords: <String>['ac', 'e6', 'gree'],
          synonyms: <String>[],
          diagnosticNodes: <DiagnosticNode>[],
          repairSteps: <RepairStep>[],
        ),
        const RepairGuide(
          id: 'breaker_tripping_repeatedly',
          title: 'Main DB breaker or MCB tripping repeatedly',
          category: 'Electrical & UPS',
          skillTag: SkillTag.homeDiy,
          estimatedMinutes: 15,
          diyCostPkrMin: 0,
          diyCostPkrMax: 0,
          techCostPkrMin: 1200,
          techCostPkrMax: 4000,
          toolsNeeded: <String>[],
          safetyLevel: SafetyLevel.danger,
          safetyWarning: '',
          keywords: <String>['breaker', 'db', 'burn'],
          synonyms: <String>[],
          diagnosticNodes: <DiagnosticNode>[],
          repairSteps: <RepairStep>[],
        ),
      ];
      final codes = <ApplianceErrorCode>[
        const ApplianceErrorCode(
          code: 'E6',
          brand: 'Gree',
          applianceType: 'Inverter AC',
          meaning: 'Communication fault',
          severity: SafetyLevel.caution,
          linkedGuideId: 'ac_indoor_outdoor_comm',
          quickChecks: <String>['Reset breaker'],
          romanUrduKeywords: <String>['ac', 'e6'],
          isModelDependent: false,
        ),
      ];

      final acResult = demo.runScenario('demo_ac_e6', guides, codes);
      expect(acResult.hasLocalMatch, isTrue);
      expect(acResult.matches.first.guide.id, 'ac_indoor_outdoor_comm');
      expect(acResult.hardStopDanger, isFalse);

      final dbResult = demo.runScenario('demo_db_burnt', guides, codes);
      expect(dbResult.hardStopDanger, isTrue);
    });
  });
}
