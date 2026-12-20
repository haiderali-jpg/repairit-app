import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app.dart';
import 'services/services.dart';
import 'state/repair_provider.dart';
import 'state/settings_provider.dart';
import 'ui/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Edge-to-edge warm paper system bars matching the #F6F4EE canvas.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.systemUiOverlayStyle);

  // Disable runtime network fetching so bundled assets/fonts/*.ttf are used 100% offline.
  GoogleFonts.config.allowRuntimeFetching = false;

  final assetRepository = AssetRepository();
  final storageService = StorageService();
  final mediaService = MediaService();
  final geminiService = GeminiTriageService();
  final emergencyCallService = EmergencyCallService();

  final repairProvider = RepairProvider(
    assetRepository: assetRepository,
    storageService: storageService,
    mediaService: mediaService,
  );
  final settingsProvider = SettingsProvider(
    storageService: storageService,
    geminiService: geminiService,
  );

  await Future.wait<void>(<Future<void>>[
    repairProvider.initialize(),
    settingsProvider.load(),
  ]);

  runApp(
    RepairItApp(
      repairProvider: repairProvider,
      settingsProvider: settingsProvider,
      mediaService: mediaService,
      geminiService: geminiService,
      emergencyCallService: emergencyCallService,
    ),
  );
}
