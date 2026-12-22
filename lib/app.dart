import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'services/services.dart';
import 'state/auth_provider.dart';
import 'state/repair_provider.dart';
import 'state/settings_provider.dart';
import 'ui/screens/home_shell.dart';
import 'ui/theme/app_theme.dart';
import 'ui/theme/app_typography.dart';

/// Root Material 3 application widget for RepairIt supporting locked Light and
/// Dark palettes, edge-to-edge system bars, and deterministic offline testing.
class RepairItApp extends StatelessWidget {
  /// Creates the RepairIt app widget.
  const RepairItApp({
    super.key,
    required this.repairProvider,
    required this.settingsProvider,
    required this.mediaService,
    required this.geminiService,
    required this.emergencyCallService,
    this.authProvider,
    this.useGoogleFonts = true,
  });

  /// Repair guides, codes, bookmarks, drafts, and history state.
  final RepairProvider repairProvider;

  /// ThemeMode, Demo Mode, and Gemini API key settings state.
  final SettingsProvider settingsProvider;

  /// Optional non-blocking account session state.
  final AuthProvider? authProvider;

  /// Image capture/gallery and thumbnail cleanup service.
  final MediaService mediaService;

  /// Gemini REST triage client.
  final GeminiTriageService geminiService;

  /// Emergency dialer launcher with clipboard fallback.
  final EmergencyCallService emergencyCallService;

  /// Uses bundled static fonts in production; `false` in widget tests.
  final bool useGoogleFonts;

  @override
  Widget build(BuildContext context) {
    final typography = AppTypography(useGoogleFonts: useGoogleFonts);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<RepairProvider>.value(value: repairProvider),
        ChangeNotifierProvider<SettingsProvider>.value(value: settingsProvider),
        if (authProvider != null)
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider!)
        else
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        Provider<MediaService>.value(value: mediaService),
        Provider<GeminiTriageService>.value(value: geminiService),
        Provider<EmergencyCallService>.value(value: emergencyCallService),
      ],
      child: AppTextScope(
        typography: typography,
        child: Consumer<SettingsProvider>(
          builder: (context, settings, _) {
            return MaterialApp(
              title: 'RepairIt',
              debugShowCheckedModeBanner: false,
              themeMode: settings.themeMode,
              theme: AppTheme.light(useGoogleFonts: useGoogleFonts),
              darkTheme: AppTheme.dark(useGoogleFonts: useGoogleFonts),
              builder: (context, child) {
                final overlay = AppTheme.systemUiOverlayStyleFor(
                  Theme.of(context).brightness,
                );
                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: overlay,
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: const HomeShell(),
            );
          },
        ),
      ),
    );
  }
}
