import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/engine/engine.dart';
import 'package:repairit/services/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('StorageService persistence & recovery', () {
    test('roundtrips app data and settings cleanly', () async {
      final storage = StorageService();
      final now = DateTime.utc(2026, 12, 19, 10, 0);

      final entry = RepairLogEntry(
        id: 'entry_1',
        guideId: 'ceiling_fan_slow_humming',
        guideTitle: 'Ceiling fan spinning slowly with low hum',
        category: 'Fans & Lighting',
        status: RepairLogStatus.fixedDiy,
        tickedSteps: const <int>[1, 2],
        notes: 'Replaced capacitor',
        savedAt: now,
      );
      final draft = DiagnosticDraft(
        guideId: 'ceiling_fan_slow_humming',
        currentNodeId: 'n2',
        history: const <DiagnosticStepRecord>[
          DiagnosticStepRecord(nodeId: 'n1', choice: DiagnosticChoice.no),
        ],
        activeNotSureHint: 'Check wall dial.',
        updatedAt: now,
      );

      await storage.saveAppData(
        bookmarkedGuideIds: const <String>['ceiling_fan_slow_humming'],
        logEntries: <RepairLogEntry>[entry],
        dismissedSafetyNotice: true,
        activeDraft: draft,
      );
      await storage.saveSettings(
        demoModeEnabled: true,
        userApiKey: 'demo-placeholder',
      );

      final loadedData = await storage.loadAppData();
      expect(loadedData.didRecoverFromCorruption, isFalse);
      expect(loadedData.bookmarkedGuideIds, <String>['ceiling_fan_slow_humming']);
      expect(loadedData.logEntries.length, 1);
      expect(loadedData.logEntries.first.notes, 'Replaced capacitor');
      expect(loadedData.dismissedSafetyNotice, isTrue);
      expect(loadedData.activeDraft?.currentNodeId, 'n2');

      final loadedSettings = await storage.loadSettings();
      expect(loadedSettings.didRecoverFromCorruption, isFalse);
      expect(loadedSettings.demoModeEnabled, isTrue);
      expect(loadedSettings.userApiKey, 'demo-placeholder');
    });

    test('recovers safely from corrupt JSON and incompatible schemaVersion', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        StorageService.dataKey: '{not valid json',
        StorageService.settingsKey: '{"schemaVersion":99,"demoModeEnabled":true}',
      });

      final storage = StorageService();
      final data = await storage.loadAppData();
      expect(data.didRecoverFromCorruption, isTrue);
      expect(data.logEntries, isEmpty);
      expect(data.bookmarkedGuideIds, isEmpty);

      final settings = await storage.loadSettings();
      expect(settings.didRecoverFromCorruption, isTrue);
      expect(settings.demoModeEnabled, isFalse);
      expect(settings.userApiKey, isEmpty);
    });

    test('seedSampleLog populates 3 entries and resetAllData cleans logs & thumbnails', () async {
      final tempDocs = Directory.systemTemp.createTempSync('repairit_storage_');
      addTearDown(() {
        if (tempDocs.existsSync()) {
          tempDocs.deleteSync(recursive: true);
        }
      });

      final thumbDir = Directory('${tempDocs.path}${Platform.pathSeparator}thumbnails')
        ..createSync(recursive: true);
      final thumbFile = File('${thumbDir.path}${Platform.pathSeparator}sample.jpg')
        ..writeAsBytesSync(<int>[1, 2, 3]);

      final mediaService = MediaService(
        documentsDirProvider: () async => tempDocs,
      );
      final storage = StorageService();

      await storage.saveSettings(
        demoModeEnabled: true,
        userApiKey: 'keep-me-placeholder',
      );
      final seeded = await storage.seedSampleLog();
      expect(seeded.length, 3);
      expect(thumbFile.existsSync(), isTrue);

      await storage.resetAllData(mediaService: mediaService);

      final afterReset = await storage.loadAppData();
      expect(afterReset.logEntries, isEmpty);
      expect(afterReset.bookmarkedGuideIds, isEmpty);
      expect(afterReset.activeDraft, isNull);
      expect(thumbDir.existsSync(), isFalse);

      // Settings remain intact across local data reset.
      final settings = await storage.loadSettings();
      expect(settings.userApiKey, 'keep-me-placeholder');
    });
  });
}
