import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Minimalist geometric RepairIt emblem rendered on a `108x108` safe-zone grid
/// matching the native Android adaptive & monochrome launcher icons.
///
/// Consists of exactly two crisp geometric forms in soft off-white (`#FAFBFD`)
/// on Workshop Cobalt (`#2563A8`):
/// 1. A tilted open-end rounded wrench with a subtle handle eyelet cutout.
/// 2. A bold circular spark/bolt dot nestled inside the open wrench jaw.
class RepairItLogo extends StatelessWidget {
  /// Creates a RepairIt brand mark widget.
  const RepairItLogo({
    super.key,
    this.size = 40.0,
    this.showBadge = true,
    this.backgroundColor = defaultBackgroundColor,
    this.foregroundColor = defaultForegroundColor,
    this.borderRadius,
  });

  /// Locked RepairIt Workshop Cobalt brand background (`#2563A8`).
  static const Color defaultBackgroundColor = Color(0xFF2563A8);

  /// Soft off-white emblem foreground (`#FAFBFD`).
  static const Color defaultForegroundColor = Color(0xFFFAFBFD);

  /// Rendered width and height in logical pixels.
  final double size;

  /// When true, draws the rounded-square cobalt app-icon badge behind the mark.
  final bool showBadge;

  /// Badge background color when [showBadge] is true.
  final Color backgroundColor;

  /// Emblem foreground fill color.
  final Color foregroundColor;

  /// Custom badge corner radius (defaults to `size * 0.28`).
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final mark = CustomPaint(
      size: Size.square(size),
      painter: _RepairItLogoPainter(foregroundColor: foregroundColor),
    );

    if (!showBadge) {
      return SizedBox.square(
        dimension: size,
        child: mark,
      );
    }

    return Semantics(
      label: 'RepairIt logo',
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(borderRadius ?? size * 0.28),
        ),
        clipBehavior: Clip.antiAlias,
        child: mark,
      ),
    );
  }
}

class _RepairItLogoPainter extends CustomPainter {
  const _RepairItLogoPainter({required this.foregroundColor});

  final Color foregroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 108.0;
    canvas.save();
    canvas.translate(
      (size.width - 108.0 * scale) / 2.0,
      (size.height - 108.0 * scale) / 2.0,
    );
    canvas.scale(scale, scale);

    final fill = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Shape 1: Tilted open-end rounded wrench centered at (57, 51), rotated -45°.
    canvas.save();
    canvas.translate(57.0, 51.0);
    canvas.rotate(-math.pi / 4.0);

    const headRadius = 17.5;
    const handleLength = 27.577164466275352; // 19.5 * sqrt(2) -> center (37.5, 70.5)
    const handleHalfWidth = 6.5;
    const jawHalfHeight = 6.8;
    const jawBackU = 3.0;
    const eyeletRadius = 2.6;

    final headPath = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: headRadius));

    final handlePath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(
            -handleLength - handleHalfWidth,
            -handleHalfWidth,
            0.0,
            handleHalfWidth,
          ),
          const Radius.circular(handleHalfWidth),
        ),
      );

    final bodyPath = Path.combine(PathOperation.union, headPath, handlePath);

    final jawCutout = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(
            jawBackU - jawHalfHeight,
            -jawHalfHeight,
            headRadius + 6.0,
            jawHalfHeight,
          ),
          const Radius.circular(jawHalfHeight),
        ),
      );

    final eyeletCutout = Path()
      ..addOval(
        Rect.fromCircle(
          center: const Offset(-handleLength, 0.0),
          radius: eyeletRadius,
        ),
      );

    var wrenchPath = Path.combine(PathOperation.difference, bodyPath, jawCutout);
    wrenchPath = Path.combine(PathOperation.difference, wrenchPath, eyeletCutout);
    canvas.drawPath(wrenchPath, fill);

    canvas.restore();

    // Shape 2: Crisp spark/bolt dot floating cleanly inside the open wrench jaw.
    canvas.drawCircle(const Offset(70.5, 37.5), 4.9, fill);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RepairItLogoPainter oldDelegate) =>
      oldDelegate.foregroundColor != foregroundColor;
}
