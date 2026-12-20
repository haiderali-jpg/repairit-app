import 'package:flutter/material.dart';

import '../../engine/engine.dart';

/// Supported geometric appliance silhouettes used across the launcher grid,
/// manual cards, and the 3-stage [ApplianceMorphRoute] transition.
enum ApplianceKind {
  splitAc,
  refrigerator,
  ups,
  washer,
  microwave,
  geyser,
  general;

  /// All 6 featured Home Appliance Launcher tiles.
  static const List<ApplianceKind> featured = <ApplianceKind>[
    ApplianceKind.splitAc,
    ApplianceKind.refrigerator,
    ApplianceKind.ups,
    ApplianceKind.washer,
    ApplianceKind.microwave,
    ApplianceKind.geyser,
  ];

  /// Short label shown on launcher tiles.
  String get shortLabel {
    switch (this) {
      case ApplianceKind.splitAc:
        return 'AC';
      case ApplianceKind.refrigerator:
        return 'Fridge';
      case ApplianceKind.ups:
        return 'UPS';
      case ApplianceKind.washer:
        return 'Washer';
      case ApplianceKind.microwave:
        return 'Microwave';
      case ApplianceKind.geyser:
        return 'Geyser';
      case ApplianceKind.general:
        return 'Tools';
    }
  }

  /// Display title shown on the appliance guide destination screen.
  String get title {
    switch (this) {
      case ApplianceKind.splitAc:
        return 'Split AC';
      case ApplianceKind.refrigerator:
        return 'Refrigerator';
      case ApplianceKind.ups:
        return 'UPS & Power';
      case ApplianceKind.washer:
        return 'Washing Machine';
      case ApplianceKind.microwave:
        return 'Microwave';
      case ApplianceKind.geyser:
        return 'Water Geyser';
      case ApplianceKind.general:
        return 'Repair Tools';
    }
  }

  /// Compact subtitle describing covered faults.
  String get subtitle {
    switch (this) {
      case ApplianceKind.splitAc:
        return 'Cooling, E6 & ice';
      case ApplianceKind.refrigerator:
        return 'Compressor & frost';
      case ApplianceKind.ups:
        return '220V backup & DB';
      case ApplianceKind.washer:
        return 'Drain, spin & UE';
      case ApplianceKind.microwave:
        return 'Latch & heating';
      case ApplianceKind.geyser:
        return 'Gas & electric';
      case ApplianceKind.general:
        return 'Household guides';
    }
  }

  /// Whether [guide] belongs under this appliance launcher.
  bool matchesGuide(RepairGuide guide) {
    switch (this) {
      case ApplianceKind.splitAc:
        return guide.category == 'Cooling & AC';
      case ApplianceKind.refrigerator:
        return guide.id.startsWith('fridge_');
      case ApplianceKind.ups:
        return guide.category == 'Electrical & UPS';
      case ApplianceKind.washer:
        return guide.category == 'Washing Machines';
      case ApplianceKind.microwave:
        return guide.id.startsWith('microwave_');
      case ApplianceKind.geyser:
        return guide.id.contains('geyser') || guide.id.startsWith('gas_stove');
      case ApplianceKind.general:
        return true;
    }
  }

  /// Resolves the best geometric silhouette for any bundled [RepairGuide].
  static ApplianceKind fromGuide(RepairGuide guide) {
    if (guide.id.startsWith('fridge_')) return ApplianceKind.refrigerator;
    if (guide.id.startsWith('microwave_')) return ApplianceKind.microwave;
    if (guide.id.contains('geyser') || guide.id.startsWith('gas_stove')) {
      return ApplianceKind.geyser;
    }
    if (guide.category == 'Cooling & AC') return ApplianceKind.splitAc;
    if (guide.category == 'Electrical & UPS') return ApplianceKind.ups;
    if (guide.category == 'Washing Machines') return ApplianceKind.washer;
    return ApplianceKind.general;
  }

  /// Resolves the best geometric silhouette for a category label.
  static ApplianceKind fromCategory(String category) {
    switch (category) {
      case 'Cooling & AC':
        return ApplianceKind.splitAc;
      case 'Electrical & UPS':
        return ApplianceKind.ups;
      case 'Washing Machines':
        return ApplianceKind.washer;
      case 'Kitchen & Geyser':
        return ApplianceKind.geyser;
      default:
        return ApplianceKind.general;
    }
  }
}

/// Crisp geometric [CustomPainter] silhouette for household appliances.
///
/// Used inside launcher tiles, destination headers, and the Electric Orange
/// morph badge during [ApplianceMorphRoute].
class ApplianceGlyph extends StatelessWidget {
  /// Creates an appliance silhouette glyph.
  const ApplianceGlyph({
    super.key,
    required this.kind,
    this.size = 32,
    this.color = const Color(0xFF111114),
    this.accentColor,
    this.strokeWidth = 2.0,
  });

  /// Appliance silhouette to paint.
  final ApplianceKind kind;

  /// Square bounding dimension in logical pixels.
  final double size;

  /// Primary line/fill ink color (typically white or carbon black).
  final Color color;

  /// Optional secondary detail tint (defaults to [color]).
  final Color? accentColor;

  /// Stroke width relative to a `48x48` nominal artboard.
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _ApplianceGlyphPainter(
            kind: kind,
            color: color,
            accentColor: accentColor ?? color,
            strokeWidth: strokeWidth,
          ),
        ),
      ),
    );
  }
}

class _ApplianceGlyphPainter extends CustomPainter {
  const _ApplianceGlyphPainter({
    required this.kind,
    required this.color,
    required this.accentColor,
    required this.strokeWidth,
  });

  final ApplianceKind kind;
  final Color color;
  final Color accentColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 48.0;
    canvas.save();
    canvas.scale(scale, scale);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final accentStroke = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final accentFill = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    switch (kind) {
      case ApplianceKind.splitAc:
        _paintSplitAc(canvas, stroke, accentStroke, accentFill);
        break;
      case ApplianceKind.refrigerator:
        _paintRefrigerator(canvas, stroke, accentFill);
        break;
      case ApplianceKind.ups:
        _paintUps(canvas, stroke, accentStroke, accentFill);
        break;
      case ApplianceKind.washer:
        _paintWasher(canvas, stroke, accentStroke, fill);
        break;
      case ApplianceKind.microwave:
        _paintMicrowave(canvas, stroke, accentStroke, accentFill);
        break;
      case ApplianceKind.geyser:
        _paintGeyser(canvas, stroke, accentStroke, accentFill);
        break;
      case ApplianceKind.general:
        _paintGeneral(canvas, stroke, accentFill);
        break;
    }

    canvas.restore();
  }

  void _paintSplitAc(
    Canvas canvas,
    Paint stroke,
    Paint accentStroke,
    Paint accentFill,
  ) {
    // Sleek wall-mounted indoor unit housing
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(5, 10, 38, 16),
        const Radius.circular(4),
      ),
      stroke,
    );
    // Display status dot
    canvas.drawCircle(const Offset(36.5, 15.5), 1.6, accentFill);
    // Angled bottom louver bar
    canvas.drawLine(const Offset(9, 22), const Offset(39, 22), stroke);
    canvas.drawLine(const Offset(11, 26), const Offset(13, 29), stroke);
    canvas.drawLine(const Offset(37, 26), const Offset(35, 29), stroke);
    // 3 curved cool-air waves
    for (final x in <double>[15, 24, 33]) {
      final path = Path()
        ..moveTo(x, 30)
        ..quadraticBezierTo(x - 3.2, 34.5, x, 38.5)
        ..quadraticBezierTo(x + 2.6, 41, x, 43);
      canvas.drawPath(path, accentStroke);
    }
  }

  void _paintRefrigerator(Canvas canvas, Paint stroke, Paint accentFill) {
    // Tall dual-door silhouette
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(12, 5, 24, 37),
        const Radius.circular(4),
      ),
      stroke,
    );
    // Freezer / fridge horizontal split
    canvas.drawLine(const Offset(12, 19), const Offset(36, 19), stroke);
    // Recessed vertical handles
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, 10, 2.5, 5.5),
        const Radius.circular(1.2),
      ),
      accentFill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, 23, 2.5, 9.5),
        const Radius.circular(1.2),
      ),
      accentFill,
    );
    // Leveling feet
    canvas.drawLine(const Offset(16, 42), const Offset(16, 44), stroke);
    canvas.drawLine(const Offset(32, 42), const Offset(32, 44), stroke);
  }

  void _paintUps(
    Canvas canvas,
    Paint stroke,
    Paint accentStroke,
    Paint accentFill,
  ) {
    // Compact inverter / UPS chassis
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(7, 10, 34, 28),
        const Radius.circular(4),
      ),
      stroke,
    );
    // Top ventilation notch line
    canvas.drawLine(const Offset(12, 15.5), const Offset(22, 15.5), stroke);
    canvas.drawCircle(const Offset(34.5, 15.5), 1.6, accentFill);
    // Bold lightning bolt / power surge indicator
    final bolt = Path()
      ..moveTo(25.5, 19.5)
      ..lineTo(19.5, 27.5)
      ..lineTo(24.5, 27.5)
      ..lineTo(22.5, 34.5)
      ..lineTo(28.5, 25.5)
      ..lineTo(23.5, 25.5)
      ..close();
    canvas.drawPath(bolt, accentFill);
    // Subtle sine tail indicators
    final wave = Path()
      ..moveTo(11, 28)
      ..quadraticBezierTo(13.5, 24.5, 16, 28);
    canvas.drawPath(wave, accentStroke);
    final waveR = Path()
      ..moveTo(32, 28)
      ..quadraticBezierTo(34.5, 31.5, 37, 28);
    canvas.drawPath(waveR, accentStroke);
    // Base feet
    canvas.drawLine(const Offset(13, 38), const Offset(13, 41), stroke);
    canvas.drawLine(const Offset(35, 38), const Offset(35, 41), stroke);
  }

  void _paintWasher(
    Canvas canvas,
    Paint stroke,
    Paint accentStroke,
    Paint fill,
  ) {
    // Front-load cabinet
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(9, 6, 30, 36),
        const Radius.circular(4),
      ),
      stroke,
    );
    // Control fascia divider
    canvas.drawLine(const Offset(9, 15), const Offset(39, 15), stroke);
    canvas.drawLine(const Offset(14, 10.5), const Offset(21, 10.5), stroke);
    canvas.drawCircle(const Offset(33, 10.5), 2.0, fill);
    canvas.drawCircle(const Offset(27.5, 10.5), 1.4, fill);
    // Drum porthole
    canvas.drawCircle(const Offset(24, 28.5), 9.5, stroke);
    // Curved water wave inside drum
    final water = Path()
      ..moveTo(16, 29)
      ..quadraticBezierTo(20, 26, 24, 29)
      ..quadraticBezierTo(28, 32, 32, 28.5);
    canvas.drawPath(water, accentStroke);
  }

  void _paintMicrowave(
    Canvas canvas,
    Paint stroke,
    Paint accentStroke,
    Paint accentFill,
  ) {
    // Outer chassis
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(5, 12, 38, 25),
        const Radius.circular(4),
      ),
      stroke,
    );
    // Door window
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(9, 16, 22, 17),
        const Radius.circular(2.5),
      ),
      stroke,
    );
    // Heat waves inside window
    for (final x in <double>[15.5, 20, 24.5]) {
      final heat = Path()
        ..moveTo(x, 29)
        ..quadraticBezierTo(x - 1.8, 26, x, 24)
        ..quadraticBezierTo(x + 1.8, 22, x, 19.5);
      canvas.drawPath(heat, accentStroke);
    }
    // Side keypad dots
    canvas.drawCircle(const Offset(36.5, 19), 1.5, accentFill);
    canvas.drawCircle(const Offset(36.5, 24), 1.5, accentFill);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(34.5, 28, 4, 4.5),
        const Radius.circular(1.2),
      ),
      accentFill,
    );
    // Feet
    canvas.drawLine(const Offset(11, 37), const Offset(11, 40), stroke);
    canvas.drawLine(const Offset(37, 37), const Offset(37, 40), stroke);
  }

  void _paintGeyser(
    Canvas canvas,
    Paint stroke,
    Paint accentStroke,
    Paint accentFill,
  ) {
    // Cylindrical tank body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(13, 6, 22, 30),
        const Radius.circular(9),
      ),
      stroke,
    );
    // Bottom cold/hot inlet pipes
    canvas.drawLine(const Offset(19, 36), const Offset(19, 43), stroke);
    canvas.drawLine(const Offset(29, 36), const Offset(29, 43), stroke);
    // Flame / heat droplet mark inside tank
    final flame = Path()
      ..moveTo(24, 14)
      ..cubicTo(29.5, 20, 30, 25.5, 24, 29)
      ..cubicTo(18, 25.5, 18.5, 20, 24, 14)
      ..close();
    canvas.drawPath(flame, accentStroke);
    canvas.drawCircle(const Offset(24, 24), 2.0, accentFill);
  }

  void _paintGeneral(Canvas canvas, Paint stroke, Paint accentFill) {
    // Crisp hexagonal bolt/tool badge
    final hex = Path()
      ..moveTo(24, 6)
      ..lineTo(39, 14.5)
      ..lineTo(39, 33.5)
      ..lineTo(24, 42)
      ..lineTo(9, 33.5)
      ..lineTo(9, 14.5)
      ..close();
    canvas.drawPath(hex, stroke);
    // Bold diagonal wrench / bolt accent
    final bolt = Path()
      ..moveTo(26, 14)
      ..lineTo(18, 25)
      ..lineTo(24, 25)
      ..lineTo(22, 34)
      ..lineTo(30, 22)
      ..lineTo(24, 22)
      ..close();
    canvas.drawPath(bolt, accentFill);
  }

  @override
  bool shouldRepaint(covariant _ApplianceGlyphPainter oldDelegate) {
    return oldDelegate.kind != kind ||
        oldDelegate.color != color ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
