import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../engine/engine.dart';
import 'media_service.dart';

/// Persisted user repair data envelope loaded from `SharedPreferences`.
class StoredAppData {
  /// Creates a stored app data snapshot.
  const StoredAppData({
    required this.bookmarkedGuideIds,
    required this.logEntries,
    required this.dismissedSafetyNotice,
    this.activeDraft,
    this.didRecoverFromCorruption = false,
  });

  /// Empty default snapshot used on first launch or after recovery.
  factory StoredAppData.empty({bool didRecoverFromCorruption = false}) {
    return StoredAppData(
      bookmarkedGuideIds: const <String>[],
      logEntries: const <RepairLogEntry>[],
      dismissedSafetyNotice: false,
      activeDraft: null,
      didRecoverFromCorruption: didRecoverFromCorruption,
    );
  }

  /// Bookmarked guide IDs.
  final List<String> bookmarkedGuideIds;

  /// Saved repair history entries.
  final List<RepairLogEntry> logEntries;

  /// Auto-saved mid-tree diagnostic draft, if any.
  final DiagnosticDraft? activeDraft;

  /// Whether the first-launch safety notice card has been dismissed.
  final bool dismissedSafetyNotice;

  /// True if corrupt JSON or an incompatible schema forced a safe reset.
  final bool didRecoverFromCorruption;
}

/// Persisted app settings envelope loaded from `SharedPreferences`.
class StoredSettings {
  /// Creates a stored settings snapshot.
  const StoredSettings({
    required this.demoModeEnabled,
    required this.userApiKey,
    this.themeMode = 'system',
    this.didRecoverFromCorruption = false,
  });

  /// Default settings snapshot (Demo Mode OFF, empty key override, system theme).
  factory StoredSettings.defaults({bool didRecoverFromCorruption = false}) {
    return StoredSettings(
      demoModeEnabled: false,
      userApiKey: '',
      themeMode: 'system',
      didRecoverFromCorruption: didRecoverFromCorruption,
    );
  }

  /// Whether Offline Demo Mode bypasses HTTP requests.
  final bool demoModeEnabled;

  /// Optional user-entered Gemini API key override.
  final String userApiKey;

  /// Persisted theme preference (`'system'`, `'light'`, or `'dark'`).
  final String themeMode;

  /// True if corrupt JSON or an incompatible schema forced a safe reset.
  final bool didRecoverFromCorruption;
}

/// Versioned `SharedPreferences` JSON storage with safe corruption recovery.
class StorageService {
  /// Creates a storage service with optional injected [preferences].
  StorageService({SharedPreferences? preferences}) : _preferences = preferences;

  /// Current JSON persistence schema version.
  static const int currentSchemaVersion = 1;

  /// `SharedPreferences` key storing bookmarks, logs, drafts, and notice state.
  static const String dataKey = 'repairit_data_v1';

  /// `SharedPreferences` key storing Demo Mode toggle and user API key.
  static const String settingsKey = 'repairit_settings_v1';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    _preferences ??= await SharedPreferences.getInstance();
    return _preferences!;
  }

  /// Loads persisted app data, resetting safely if JSON or schema is invalid.
  Future<StoredAppData> loadAppData() async {
    final prefs = await _prefs();
    final raw = prefs.getString(dataKey);
    if (raw == null || raw.trim().isEmpty) {
      return StoredAppData.empty();
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return await _recoverAppData(prefs);
      }
      final map = Map<String, dynamic>.from(decoded);
      if (map['schemaVersion'] != currentSchemaVersion) {
        return await _recoverAppData(prefs);
      }

      final rawBookmarks = map['bookmarkedGuideIds'];
      final bookmarks = rawBookmarks is List
          ? rawBookmarks.whereType<String>().toList()
          : <String>[];

      final rawLogs = map['logEntries'];
      final logs = <RepairLogEntry>[];
      if (rawLogs is List) {
        for (final item in rawLogs) {
          if (item is Map<String, dynamic>) {
            logs.add(RepairLogEntry.fromJson(item));
          } else if (item is Map) {
            logs.add(RepairLogEntry.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }

      DiagnosticDraft? draft;
      final rawDraft = map['activeDraft'];
      if (rawDraft is Map<String, dynamic>) {
        draft = DiagnosticDraft.fromJson(rawDraft);
      } else if (rawDraft is Map) {
        draft = DiagnosticDraft.fromJson(Map<String, dynamic>.from(rawDraft));
      }

      return StoredAppData(
        bookmarkedGuideIds: bookmarks,
        logEntries: logs,
        activeDraft: draft,
        dismissedSafetyNotice: map['dismissedSafetyNotice'] == true,
      );
    } on FormatException {
      return _recoverAppData(prefs);
    }
  }

  /// Persists app data wrapped with `schemaVersion: 1`.
  Future<void> saveAppData({
    required List<String> bookmarkedGuideIds,
    required List<RepairLogEntry> logEntries,
    required bool dismissedSafetyNotice,
    DiagnosticDraft? activeDraft,
  }) async {
    final prefs = await _prefs();
    final payload = <String, dynamic>{
      'schemaVersion': currentSchemaVersion,
      'bookmarkedGuideIds': bookmarkedGuideIds,
      'logEntries': logEntries.map((e) => e.toJson()).toList(),
      'dismissedSafetyNotice': dismissedSafetyNotice,
      if (activeDraft != null) 'activeDraft': activeDraft.toJson(),
    };
    await prefs.setString(dataKey, jsonEncode(payload));
  }

  /// Loads persisted settings, resetting safely if JSON or schema is invalid.
  Future<StoredSettings> loadSettings() async {
    final prefs = await _prefs();
    final raw = prefs.getString(settingsKey);
    if (raw == null || raw.trim().isEmpty) {
      return StoredSettings.defaults();
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return await _recoverSettings(prefs);
      }
      final map = Map<String, dynamic>.from(decoded);
      if (map['schemaVersion'] != currentSchemaVersion) {
        return await _recoverSettings(prefs);
      }

      return StoredSettings(
        demoModeEnabled: map['demoModeEnabled'] == true,
        userApiKey: (map['userApiKey'] as String?)?.trim() ?? '',
        themeMode: _parseThemeModeKey(map['themeMode']),
      );
    } on FormatException {
      return _recoverSettings(prefs);
    }
  }

  static String _parseThemeModeKey(Object? raw) {
    if (raw is String) {
      final normalized = raw.trim().toLowerCase();
      if (normalized == 'light' ||
          normalized == 'dark' ||
          normalized == 'system') {
        return normalized;
      }
    }
    return 'system';
  }

  /// Persists settings wrapped with `schemaVersion: 1`.
  Future<void> saveSettings({
    required bool demoModeEnabled,
    required String userApiKey,
    String themeMode = 'system',
  }) async {
    final prefs = await _prefs();
    final payload = <String, dynamic>{
      'schemaVersion': currentSchemaVersion,
      'demoModeEnabled': demoModeEnabled,
      'userApiKey': userApiKey.trim(),
      'themeMode': _parseThemeModeKey(themeMode),
    };
    await prefs.setString(settingsKey, jsonEncode(payload));
  }

  /// Returns 3 realistic Pakistani sample repair log entries for viva demos
  /// and saves them into storage.
  Future<List<RepairLogEntry>> seedSampleLog({DateTime? now}) async {
    final baseTime = now ?? DateTime.now();
    final seeded = <RepairLogEntry>[
      RepairLogEntry(
        id: 'sample_fan_fixed',
        guideId: 'ceiling_fan_slow_humming',
        guideTitle: 'Ceiling fan spinning slowly with low hum',
        category: 'Fans & Lighting',
        status: RepairLogStatus.fixedDiy,
        tickedSteps: const <int>[1, 2, 3, 4],
        notes: 'Replaced weak 2.5uF capacitor. Fan speed restored.',
        savedAt: baseTime.subtract(const Duration(days: 2)),
      ),
      RepairLogEntry(
        id: 'sample_ont_fixed',
        guideId: 'ont_red_los_blinking',
        guideTitle: 'Fiber ONT blinking red LOS light',
        category: 'Internet & Routers',
        status: RepairLogStatus.fixedDiy,
        tickedSteps: const <int>[1, 2, 3],
        notes: 'Straightened kinked yellow patch cord and rebooted ONT.',
        savedAt: baseTime.subtract(const Duration(days: 1)),
      ),
      RepairLogEntry(
        id: 'sample_ac_tech',
        guideId: 'ac_indoor_outdoor_comm',
        guideTitle: 'Inverter AC indoor-outdoor communication error',
        category: 'Cooling & AC',
        status: RepairLogStatus.calledTech,
        tickedSteps: const <int>[1, 2],
        notes: 'E6 returned after 5 min reset. Called AC technician.',
        savedAt: baseTime.subtract(const Duration(hours: 6)),
      ),
    ];

    final existing = await loadAppData();
    await saveAppData(
      bookmarkedGuideIds: existing.bookmarkedGuideIds,
      logEntries: seeded,
      dismissedSafetyNotice: existing.dismissedSafetyNotice,
      activeDraft: existing.activeDraft,
    );
    return seeded;
  }

  /// Clears saved bookmarks, logs, drafts, and thumbnails while preserving
  /// user settings (such as their API key) for smooth viva resets.
  Future<void> resetAllData({MediaService? mediaService}) async {
    await saveAppData(
      bookmarkedGuideIds: const <String>[],
      logEntries: const <RepairLogEntry>[],
      dismissedSafetyNotice: false,
      activeDraft: null,
    );
    if (mediaService != null) {
      await mediaService.clearThumbnailsDirectory();
    }
  }

  Future<StoredAppData> _recoverAppData(SharedPreferences prefs) async {
    final empty = StoredAppData.empty(didRecoverFromCorruption: true);
    await prefs.setString(
      dataKey,
      jsonEncode(<String, dynamic>{
        'schemaVersion': currentSchemaVersion,
        'bookmarkedGuideIds': const <String>[],
        'logEntries': const <Map<String, dynamic>>[],
        'dismissedSafetyNotice': false,
      }),
    );
    return empty;
  }

  Future<StoredSettings> _recoverSettings(SharedPreferences prefs) async {
    final defaults = StoredSettings.defaults(didRecoverFromCorruption: true);
    await prefs.setString(
      settingsKey,
      jsonEncode(<String, dynamic>{
        'schemaVersion': currentSchemaVersion,
        'demoModeEnabled': false,
        'userApiKey': '',
        'themeMode': 'system',
      }),
    );
    return defaults;
  }
}
