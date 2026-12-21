/// Strict 4dp/8dp Material 3 spacing scale and Android touch-target minimums.
abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  /// Official Android minimum interactive touch target (`48x48dp`).
  static const double minTapTarget = 48.0;

  /// Standard primary and secondary pill button height (`48dp`).
  static const double buttonHeight = 48.0;
}

/// Soft Material 3 corner-radius hierarchy.
///
/// Cards and containers use `22dp` (`20–24dp`), thumbnails/controls/banners
/// use `14dp` (`12–16dp`), primary buttons and chips use `StadiumBorder`
/// (`999dp`), and modal sheets use `28dp` top corners.
abstract final class AppRadii {
  /// Outer tonal cards and containers (`22dp`).
  static const double container = 22.0;

  /// Standalone primary and secondary `StadiumBorder` pill buttons (`999dp`).
  static const double button = 999.0;

  /// Inner controls, thumbnails, banners, and inputs (`14dp`).
  static const double control = 14.0;

  /// Modal bottom sheet top corners (`28dp`).
  static const double sheet = 28.0;
}
