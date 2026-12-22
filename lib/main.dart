import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'services/services.dart';
import 'state/auth_provider.dart';
import 'state/repair_provider.dart';
import 'state/settings_provider.dart';
import 'ui/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Edge-to-edge soft mist system bars matching the #F3F5F8 canvas.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.systemUiOverlayStyle);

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
  AuthRepository authRepository = LocalAuthRepository();
  try {
    await Firebase.initializeApp();
    authRepository = FirebaseAuthRepository();
  } catch (_) {
    // Graceful fallback when running locally without Firebase config.
    authRepository = LocalAuthRepository();
  }
  final authProvider = AuthProvider(repository: authRepository);

  await Future.wait<void>(<Future<void>>[
    repairProvider.initialize(),
    settingsProvider.load(),
    authProvider.load(),
  ]);

  runApp(
    RepairItApp(
      repairProvider: repairProvider,
      settingsProvider: settingsProvider,
      authProvider: authProvider,
      mediaService: mediaService,
      geminiService: geminiService,
      emergencyCallService: emergencyCallService,
    ),
  );
}
