import 'package:flutter/material.dart';

import 'repairit_tokens.dart';

/// Convenience static aliases backed by [RepairItTokens.light] so every
/// palette value originates from a single source of truth.
abstract final class AppColors {
  static const Color canvas = Color(0xFFF6F4EE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color navBar = Color(0xFFFAF9F5);
  static const Color surfaceRecessed = Color(0xFFECE8DF);
  static const Color surfacePressed = Color(0xFFE3DED3);

  static const Color divider = Color(0x16161614);
  static const Color borderInteractive = Color(0x33161614);

  static const Color inkPrimary = Color(0xFF161614);
  static const Color inkSecondary = Color(0xFF57554E);
  static const Color inkMuted = Color(0xFF7D7A71);

  static const Color accent = Color(0xFF14532D);
  static const Color accentPressed = Color(0xFF0F3F22);
  static const Color accentInk = Color(0xFFFAF9F5);
  static const Color positive = Color(0xFF14532D);
  static const Color positiveTint = Color(0xFFE6F2EB);

  static const Color instrumentSurface = Color(0xFF15201A);
  static const Color instrumentWell = Color(0xFF1E2D24);
  static const Color instrumentInkPrimary = Color(0xFFF6F4EE);
  static const Color instrumentInkMuted = Color(0xFFA9B8AE);
  static const Color instrumentBorder = Color(0xFF24362C);

  static const Color caution = Color(0xFF9A5B13);
  static const Color cautionTint = Color(0xFFFAF1E4);

  static const Color negative = Color(0xFFB91C1C);
  static const Color negativeTint = Color(0xFFFDF2F2);
  static const Color negativeBorder = Color(0xFFF5C6C6);

  /// Reference to canonical [RepairItTokens.light].
  static const RepairItTokens tokens = RepairItTokens.light;
}
