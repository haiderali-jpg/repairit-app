import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Lightweight deterministic monochrome grain texture overlay for primary and
/// hero cards, evoking warm paper and anodized instrument panels.
///
/// Generates a fixed-seed point cloud once statically, never intercepts
/// pointer events, and returns `false` from `shouldRepaint` for identical props.
class GrainOverlay extends StatelessWidget {
  /// Creates a subtle grain overlay (~2% opacity by default).
  const GrainOverlay({
    super.key,
    this.color = const Color(0xFF161614),
    this.opacity = 0.022,
    this.borderRadius,
  });

  /// Light grain suited for dark Instrument surfaces (`#15201A`).
  const GrainOverlay.onDark({
    super.key,
    this.opacity = 0.032,
    this.borderRadius,
  }) : color = const Color(0xFFF6F4EE);

  /// Base monochrome grain tint.
  final Color color;

  /// Opacity of grain speckles (typically `0.02` to `0.035`).
  final double opacity;

  /// Optional clip radius matching the parent card.
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final paintLayer = IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _GrainPainter(
            color: color.withValues(alpha: opacity),
          ),
          size: Size.infinite,
        ),
      ),
    );

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: paintLayer,
      );
    }
    return paintLayer;
  }
}

class _GrainPainter extends CustomPainter {
  const _GrainPainter({required this.color});

  final Color color;

  /// Precomputed normalized `(x, y, size)` speckle triples using a fixed seed.
  static final List<double> _speckles = _generateSpeckles();

  static List<double> _generateSpeckles() {
    final rng = math.Random(2201958);
    const count = 240;
    final data = List<double>.filled(count * 3, 0.0);
    for (var i = 0; i < count; i++) {
      final offset = i * 3;
      data[offset] = rng.nextDouble();
      data[offset + 1] = rng.nextDouble();
      data[offset + 2] = rng.nextBool() ? 1.0 : 1.35;
    }
    return data;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;

    for (var i = 0; i < _speckles.length; i += 3) {
      final x = _speckles[i] * size.width;
      final y = _speckles[i + 1] * size.height;
      final dot = _speckles[i + 2];
      canvas.drawRect(Rect.fromLTWH(x, y, dot, dot), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GrainPainter oldDelegate) =>
      oldDelegate.color != color;
}
