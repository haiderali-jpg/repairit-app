import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'services/services.dart';
import 'state/repair_provider.dart';
import 'state/settings_provider.dart';
import 'ui/screens/home_shell.dart';
import 'ui/theme/app_theme.dart';
import 'ui/theme/app_typography.dart';

/// Root Material 3 daylight field-instrument application widget for RepairIt.
///
/// Accepts injected providers/services and [useGoogleFonts] for deterministic
/// offline widget tests.
class RepairItApp extends StatelessWidget {
  /// Creates the RepairIt app widget.
  const RepairItApp({
    super.key,
    required this.repairProvider,
    required this.settingsProvider,
    required this.mediaService,
    required this.geminiService,
    required this.emergencyCallService,
    this.useGoogleFonts = true,
  });

  /// Repair guides, codes, bookmarks, drafts, and history state.
  final RepairProvider repairProvider;

  /// Demo Mode and Gemini API key settings state.
  final SettingsProvider settingsProvider;

  /// Image capture/gallery and thumbnail cleanup service.
  final MediaService mediaService;

  /// Gemini REST triage client.
  final GeminiTriageService geminiService;

  /// Emergency dialer launcher with clipboard fallback.
  final EmergencyCallService emergencyCallService;

  /// Uses bundled `GoogleFonts` in production; false in unit/widget tests.
  final bool useGoogleFonts;

  @override
  Widget build(BuildContext context) {
    final typography = AppTypography(useGoogleFonts: useGoogleFonts);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<RepairProvider>.value(value: repairProvider),
        ChangeNotifierProvider<SettingsProvider>.value(value: settingsProvider),
        Provider<MediaService>.value(value: mediaService),
        Provider<GeminiTriageService>.value(value: geminiService),
        Provider<EmergencyCallService>.value(value: emergencyCallService),
      ],
      child: AppTextScope(
        typography: typography,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.systemUiOverlayStyle,
          child: MaterialApp(
            title: 'RepairIt',
            debugShowCheckedModeBanner: false,
            themeMode: ThemeMode.light,
            theme: AppTheme.light(useGoogleFonts: useGoogleFonts),
            home: const HomeShell(),
          ),
        ),
      ),
    );
  }
}
