import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:repairit/app.dart';
import 'package:repairit/services/services.dart';
import 'package:repairit/state/auth_provider.dart';
import 'package:repairit/state/repair_provider.dart';
import 'package:repairit/state/settings_provider.dart';
import 'package:repairit/ui/theme/app_theme.dart';
import 'package:repairit/ui/theme/app_typography.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Reads real bundled JSON assets from disk during widget tests.
///
/// Overrides [loadString] directly so `CachingAssetBundle` does not spawn a
/// background `compute()` isolate for files larger than 50 KB (`guides.json`
/// is ~92 KB), which deadlocks inside `testWidgets`'s `FakeAsync` zone.
class FileAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = File(key).readAsBytesSync();
    return ByteData.sublistView(bytes);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    return File(key).readAsStringSync();
  }
}

/// Pre-wired dependencies for deterministic `360x800` widget tests.
class TestHarness {
  TestHarness({
    required this.repairProvider,
    required this.settingsProvider,
    required this.authProvider,
    required this.mediaService,
    required this.geminiService,
    required this.emergencyCallService,
    required this.calledNumbers,
  });

  final RepairProvider repairProvider;
  final SettingsProvider settingsProvider;
  final AuthProvider authProvider;
  final MediaService mediaService;
  final GeminiTriageService geminiService;
  final EmergencyCallService emergencyCallService;
  final List<String> calledNumbers;

  /// Builds a fully initialized harness backed by real `assets/data/*.json`.
  static Future<TestHarness> create({
    Map<String, Object> initialPrefs = const <String, Object>{},
    bool launchDialerSucceeds = true,
    AuthRepository? authRepository,
  }) async {
    SharedPreferences.setMockInitialValues(initialPrefs);
    final calledNumbers = <String>[];

    final storageService = StorageService();
    final mediaService = MediaService(
      documentsDirProvider: () async => Directory.systemTemp,
    );
    final geminiService = GeminiTriageService(
      client: MockClient((_) async => http.Response('', 503)),
      buildTimeApiKey: '',
      retryDelay: Duration.zero,
    );
    final emergencyCallService = EmergencyCallService(
      urlLauncher: (uri, {mode = LaunchMode.externalApplication}) async {
        calledNumbers.add(uri.path);
        return launchDialerSucceeds;
      },
      clipboardWriter: (_) async {},
    );
    final assetRepository = AssetRepository(bundle: FileAssetBundle());

    final repairProvider = RepairProvider(
      assetRepository: assetRepository,
      storageService: storageService,
      mediaService: mediaService,
    );
    final settingsProvider = SettingsProvider(
      storageService: storageService,
      geminiService: geminiService,
      buildTimeApiKey: '',
    );
    final authProvider = AuthProvider(repository: authRepository);

    await repairProvider.initialize();
    await settingsProvider.load();
    await authProvider.load();

    return TestHarness(
      repairProvider: repairProvider,
      settingsProvider: settingsProvider,
      authProvider: authProvider,
      mediaService: mediaService,
      geminiService: geminiService,
      emergencyCallService: emergencyCallService,
      calledNumbers: calledNumbers,
    );
  }

  /// Wraps the full [RepairItApp] with explicit text scaling for tests.
  ///
  /// Defaults [requireAuthGate] to `false` so existing tab and layout tests
  /// open [HomeShell] directly; auth gate tests pass `requireAuthGate: true`.
  Widget buildApp({
    required double textScale,
    bool requireAuthGate = false,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 800),
        textScaler: TextScaler.linear(textScale),
      ),
      child: RepairItApp(
        repairProvider: repairProvider,
        settingsProvider: settingsProvider,
        authProvider: authProvider,
        mediaService: mediaService,
        geminiService: geminiService,
        emergencyCallService: emergencyCallService,
        requireAuthGate: requireAuthGate,
        useGoogleFonts: false,
      ),
    );
  }

  /// Wraps a standalone screen with providers and `360x800` scaling.
  Widget buildScreen(Widget screen, {required double textScale}) {
    const typography = AppTypography(useGoogleFonts: false);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<RepairProvider>.value(value: repairProvider),
        ChangeNotifierProvider<SettingsProvider>.value(value: settingsProvider),
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        Provider<MediaService>.value(value: mediaService),
        Provider<GeminiTriageService>.value(value: geminiService),
        Provider<EmergencyCallService>.value(value: emergencyCallService),
      ],
      child: AppTextScope(
        typography: typography,
        child: MaterialApp(
          themeMode: ThemeMode.light,
          theme: AppTheme.light(useGoogleFonts: false),
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(360, 800),
              textScaler: TextScaler.linear(textScale),
            ),
            child: screen,
          ),
        ),
      ),
    );
  }
}

/// Configures the test viewport to `360x800` logical pixels.
void configurePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

/// Scrolls the outer vertical [ListView] until [finder] is built and centered
/// inside the `360x800` viewport.
///
/// Explicitly targets the outer [ListView]'s own [Scrollable] so multi-line
/// [TextField] widgets never trigger `StateError: Too many elements`.
Future<void> scrollToAndEnsureVisible(
  WidgetTester tester,
  Finder finder, {
  Finder? scrollable,
  double delta = 200,
}) async {
  final targetScrollable = scrollable ??
      find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first;

  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      delta,
      scrollable: targetScrollable,
    );
  }
  await Scrollable.ensureVisible(
    tester.element(finder),
    alignment: 0.5,
  );
  await tester.pumpAndSettle();
}
