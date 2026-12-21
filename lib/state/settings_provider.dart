import 'package:flutter/material.dart';

import '../services/services.dart';

/// Identifies where the active Gemini API key originates from.
enum ApiKeySource {
  demoMode('Demo Mode (offline)'),
  settingsOverride('Settings override'),
  buildDefine('Build --dart-define'),
  none('No key configured');

  const ApiKeySource(this.label);

  /// Short label displayed in the Settings badge.
  final String label;
}

/// Manages Offline Demo Mode, user API key override, and API key verification.
///
/// Owned under Member 3 (`lib/state/`) and consumed by Settings and Triage UI.
class SettingsProvider extends ChangeNotifier {
  /// Creates a settings controller backed by [storageService] and [geminiService].
  SettingsProvider({
    required StorageService storageService,
    required GeminiTriageService geminiService,
    String? buildTimeApiKey,
  })  : _storageService = storageService,
        _geminiService = geminiService,
        _buildTimeApiKey =
            (buildTimeApiKey ?? const String.fromEnvironment('GEMINI_API_KEY'))
                .trim();

  final StorageService _storageService;
  final GeminiTriageService _geminiService;
  final String _buildTimeApiKey;

  bool _demoModeEnabled = false;
  String _userApiKey = '';
  ThemeMode _themeMode = ThemeMode.system;
  bool _isTestingKey = false;
  ApiKeyTestResult? _lastKeyTestResult;
  bool _didRecoverFromCorruption = false;

  /// Whether Offline Demo Mode bypasses all Gemini HTTP requests.
  bool get demoModeEnabled => _demoModeEnabled;

  /// User-entered API key override saved in local preferences.
  String get userApiKey => _userApiKey;

  /// Active Material 3 theme mode preference (`system`, `light`, or `dark`).
  ThemeMode get themeMode => _themeMode;

  /// True when a `--dart-define=GEMINI_API_KEY=...` value is compiled in.
  bool get hasBuildTimeKey => _buildTimeApiKey.isNotEmpty;

  /// Active key source taking priority order into account.
  ApiKeySource get activeKeySource {
    if (_demoModeEnabled) return ApiKeySource.demoMode;
    if (_userApiKey.trim().isNotEmpty) return ApiKeySource.settingsOverride;
    if (_buildTimeApiKey.isNotEmpty) return ApiKeySource.buildDefine;
    return ApiKeySource.none;
  }

  /// Display label for the active key source badge.
  String get activeKeySourceLabel => activeKeySource.label;

  /// True while a `testApiKey` verification request is in flight.
  bool get isTestingKey => _isTestingKey;

  /// Result from the most recent `testApiKey` call, if any.
  ApiKeyTestResult? get lastKeyTestResult => _lastKeyTestResult;

  /// True if settings storage recovered from corrupt JSON or wrong schema.
  bool get didRecoverFromCorruption => _didRecoverFromCorruption;

  /// Loads persisted settings from `SharedPreferences`.
  Future<void> load() async {
    final stored = await _storageService.loadSettings();
    _demoModeEnabled = stored.demoModeEnabled;
    _userApiKey = stored.userApiKey;
    _themeMode = _themeModeFromKey(stored.themeMode);
    _didRecoverFromCorruption = stored.didRecoverFromCorruption;
    notifyListeners();
  }

  static ThemeMode _themeModeFromKey(String key) {
    switch (key) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  static String _themeModeToKey(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  /// Updates the active theme mode and persists immediately.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    await _storageService.saveSettings(
      demoModeEnabled: _demoModeEnabled,
      userApiKey: _userApiKey,
      themeMode: _themeModeToKey(_themeMode),
    );
    notifyListeners();
  }

  /// Clears the one-time corruption recovery banner flag after UI displays it.
  void dismissCorruptionNotice() {
    if (!_didRecoverFromCorruption) return;
    _didRecoverFromCorruption = false;
    notifyListeners();
  }

  /// Toggles Offline Demo Mode and persists immediately.
  Future<void> setDemoMode(bool enabled) async {
    if (_demoModeEnabled == enabled) return;
    _demoModeEnabled = enabled;
    await _storageService.saveSettings(
      demoModeEnabled: _demoModeEnabled,
      userApiKey: _userApiKey,
      themeMode: _themeModeToKey(_themeMode),
    );
    notifyListeners();
  }

  /// Saves an in-app API key override and clears any stale test result.
  Future<void> saveUserApiKey(String key) async {
    _userApiKey = key.trim();
    _lastKeyTestResult = null;
    await _storageService.saveSettings(
      demoModeEnabled: _demoModeEnabled,
      userApiKey: _userApiKey,
      themeMode: _themeModeToKey(_themeMode),
    );
    notifyListeners();
  }

  /// Clears the in-app API key override.
  Future<void> clearUserApiKey() async {
    _userApiKey = '';
    _lastKeyTestResult = null;
    await _storageService.saveSettings(
      demoModeEnabled: _demoModeEnabled,
      userApiKey: _userApiKey,
      themeMode: _themeModeToKey(_themeMode),
    );
    notifyListeners();
  }

  /// Tests [keyToTest] (or the currently active non-demo key) against Gemini.
  Future<ApiKeyTestResult> testApiKey([String? keyToTest]) async {
    final candidate = (keyToTest ??
            (_userApiKey.trim().isNotEmpty ? _userApiKey : _buildTimeApiKey))
        .trim();

    _isTestingKey = true;
    notifyListeners();

    final result = await _geminiService.testApiKey(candidate);
    _lastKeyTestResult = result;
    _isTestingKey = false;
    notifyListeners();
    return result;
  }
}
