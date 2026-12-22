import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

/// Uniform 1.5px stroke (`LucideIcons300`) icon registry for RepairIt.
///
/// Centralized so every tab, card, button, and empty state shares a single
/// optical weight with zero Material/Lucide icon mixing.
abstract final class AppIcons {
  /// Standard UI icon size.
  static const double size = 20.0;

  /// Compact icon size for inline chips and metadata strips.
  static const double sizeCompact = 16.0;

  // Navigation tabs
  static const IconData diagnose = LucideIcons300.wrench;
  static const IconData codes = LucideIcons300.hash;
  static const IconData log = LucideIcons300.clipboardList;
  static const IconData settings = LucideIcons300.slidersHorizontal;

  // Common actions
  static const IconData camera = LucideIcons300.camera;
  static const IconData gallery = LucideIcons300.image;
  static const IconData imageOff = LucideIcons300.imageOff;
  static const IconData search = LucideIcons300.search;
  static const IconData close = LucideIcons300.x;
  static const IconData back = LucideIcons300.arrowLeft;
  static const IconData chevronRight = LucideIcons300.chevronRight;
  static const IconData chevronDown = LucideIcons300.chevronDown;
  static const IconData check = LucideIcons300.check;
  static const IconData copy = LucideIcons300.copy;
  static const IconData delete = LucideIcons300.trash2;
  static const IconData bookmark = LucideIcons300.bookmark;
  static const IconData bookmarkActive = LucideIcons300.bookmarkCheck;
  static const IconData bookOpen = LucideIcons300.bookOpen;
  static const IconData phone = LucideIcons300.phoneCall;
  static const IconData eye = LucideIcons300.eye;
  static const IconData eyeOff = LucideIcons300.eyeOff;
  static const IconData fileText = LucideIcons300.fileText;
  static const IconData database = LucideIcons300.database;
  static const IconData refresh = LucideIcons300.rotateCcw;
  static const IconData play = LucideIcons300.play;
  static const IconData pause = LucideIcons300.pause;
  static const IconData timer = LucideIcons300.timer;
  static const IconData clock = LucideIcons300.clock;

  // Auth & appearance
  static const IconData user = LucideIcons300.user;
  static const IconData mail = LucideIcons300.mail;
  static const IconData lock = LucideIcons300.lock;
  static const IconData logOut = LucideIcons300.logOut;
  static const IconData sun = LucideIcons300.sun;
  static const IconData moon = LucideIcons300.moon;

  // Status & safety
  static const IconData danger = LucideIcons300.triangleAlert;
  static const IconData shieldAlert = LucideIcons300.shieldAlert;
  static const IconData shieldCheck = LucideIcons300.shieldCheck;
  static const IconData info = LucideIcons300.info;
  static const IconData wifiOff = LucideIcons300.wifiOff;
  static const IconData key = LucideIcons300.keyRound;

  // Categories (8)
  static const IconData cooling = LucideIcons300.thermometer;
  static const IconData electrical = LucideIcons300.zap;
  static const IconData internet = LucideIcons300.router;
  static const IconData plumbing = LucideIcons300.droplets;
  static const IconData fans = LucideIcons300.wind;
  static const IconData kitchen = LucideIcons300.flame;
  static const IconData washing = LucideIcons300.washingMachine;
  static const IconData stabilizer = LucideIcons300.gauge;

  /// Returns the matching 1.5px stroke icon for a bundled appliance category.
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
