import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

/// Centralized `flutter_lucide` icon registry for RepairIt.
///
/// This is the ONLY file importing `package:flutter_lucide` so any future
/// icon rename only requires editing one place. Zero sparkle/AI-magic icons.
abstract final class AppIcons {
  /// Uniform icon size enforced across the entire UI.
  static const double size = 20.0;

  // Navigation tabs
  static const IconData diagnose = LucideIcons.wrench;
  static const IconData codes = LucideIcons.hash;
  static const IconData log = LucideIcons.clipboard_list;
  static const IconData settings = LucideIcons.sliders_horizontal;

  // Common actions
  static const IconData camera = LucideIcons.camera;
  static const IconData gallery = LucideIcons.image;
  static const IconData imageOff = LucideIcons.image_off;
  static const IconData search = LucideIcons.search;
  static const IconData close = LucideIcons.x;
  static const IconData back = LucideIcons.arrow_left;
  static const IconData chevronRight = LucideIcons.chevron_right;
  static const IconData check = LucideIcons.check;
  static const IconData copy = LucideIcons.copy;
  static const IconData delete = Icons.delete_outline;
  static const IconData bookmark = LucideIcons.bookmark;
  static const IconData bookmarkActive = LucideIcons.bookmark_check;
  static const IconData phone = LucideIcons.phone;
  static const IconData eye = LucideIcons.eye;
  static const IconData eyeOff = LucideIcons.eye_off;
  static const IconData fileText = LucideIcons.file_text;
  static const IconData database = LucideIcons.database;
  static const IconData refresh = LucideIcons.rotate_ccw;
  static const IconData play = LucideIcons.play;
  static const IconData pause = LucideIcons.pause;
  static const IconData clock = LucideIcons.clock;

  // Status & safety
  static const IconData danger = Icons.warning_amber_rounded;
  static const IconData info = LucideIcons.info;
  static const IconData shieldCheck = LucideIcons.shield_check;
  static const IconData wifiOff = LucideIcons.wifi_off;
  static const IconData key = LucideIcons.key_round;

  // Categories (8)
  static const IconData cooling = LucideIcons.snowflake;
  static const IconData electrical = LucideIcons.zap;
  static const IconData internet = LucideIcons.router;
  static const IconData plumbing = LucideIcons.droplets;
  static const IconData fans = LucideIcons.fan;
  static const IconData kitchen = LucideIcons.flame;
  static const IconData washing = Icons.local_laundry_service_outlined;
  static const IconData stabilizer = Icons.tune;

  /// Returns the matching utilitarian `20px` icon for a bundled category.
  static IconData forCategory(String category) {
    switch (category) {
      case 'Cooling & AC':
        return cooling;
      case 'Electrical & UPS':
        return electrical;
      case 'Internet & Routers':
        return internet;
      case 'Plumbing & Water':
        return plumbing;
      case 'Fans & Lighting':
        return fans;
      case 'Kitchen & Geyser':
        return kitchen;
      case 'Washing Machines':
        return washing;
      case 'Dispensers & Stabilizers':
        return stabilizer;
      default:
        return diagnose;
    }
  }
}
