import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'services/services.dart';
import 'state/auth_provider.dart';
import 'state/repair_provider.dart';
import 'state/settings_provider.dart';
import 'ui/screens/auth_screen.dart';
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
    this.requireAuthGate = true,
    this.useGoogleFonts = true,
  });

  /// Repair guides, codes, bookmarks, drafts, and history state.
  final RepairProvider repairProvider;

  /// ThemeMode, Demo Mode, and Gemini API key settings state.
  final SettingsProvider settingsProvider;

  /// Optional account session state.
  final AuthProvider? authProvider;

  /// When true (default in production), gates [HomeShell] behind [AuthScreen]
  /// with a smooth animated transition until the user signs in.
  final bool requireAuthGate;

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
              home: requireAuthGate ? const _AuthGate() : const HomeShell(),
            );
          },
        ),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final isSignedIn = context.select<AuthProvider, bool>(
      (auth) => auth.isSignedIn,
    );
    final duration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 320),
    );

    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final fade = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        final slide = Tween<Offset>(
          begin: const Offset(0.0, 0.025),
          end: Offset.zero,
        ).animate(fade);
        final scale = Tween<double>(begin: 0.97, end: 1.0).animate(fade);

        return FadeTransition(
          opacity: fade,
          child: SlideTransition(
            position: slide,
            child: ScaleTransition(
              scale: scale,
              child: child,
            ),
          ),
        );
      },
      child: isSignedIn
          ? const HomeShell(key: ValueKey<String>('home_gate_shell'))
          : const AuthScreen(
              key: ValueKey<String>('auth_gate_screen'),
              isGatekeeper: true,
            ),
    );
  }
}
