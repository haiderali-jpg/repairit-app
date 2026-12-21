import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'kinetic_button.dart';

/// Four quirky broken household cartoon states cycled on tap.
enum _MascotKind {
  splitAc,
  fridge,
  washer,
  ups,
}

class _MascotSpec {
  const _MascotSpec({
    required this.kind,
    required this.name,
    required this.caption,
  });

  final _MascotKind kind;
  final String name;
  final String caption;
}

const List<_MascotSpec> _mascotSpecs = <_MascotSpec>[
  _MascotSpec(
    kind: _MascotKind.splitAc,
    name: 'Split AC',
    caption: 'Dripping again? Tap me.',
  ),
  _MascotSpec(
    kind: _MascotKind.fridge,
    name: 'Fridge',
    caption: "Door's ajar & sweating!",
  ),
  _MascotSpec(
    kind: _MascotKind.washer,
    name: 'Washer',
    caption: 'Spin cycle got me dizzy.',
  ),
  _MascotSpec(
    kind: _MascotKind.ups,
    name: 'UPS',
    caption: 'Beeping at 220V again...',
  ),
];

/// Bright, soft-tinted Interactive Broken Appliance Workshop Card for the Home
/// screen. Draws 4 expressive vector cartoons with rounded strokes, eyes, and
/// tiny props using a strictly finite `480ms` [AnimationController] (zero
/// infinite idle loops so `tester.pumpAndSettle()` terminates cleanly).
class InteractiveApplianceMascot extends StatefulWidget {
  /// Creates the interactive broken appliance workshop hero card.
  const InteractiveApplianceMascot({
    super.key,
    required this.controller,
    required this.searchQuery,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.onStartPhotoTriage,
  });

  /// Controller for the symptom search field.
  final TextEditingController controller;

  /// Current search query text.
  final String searchQuery;

  /// Invoked when the user types in the symptom search field.
  final ValueChanged<String> onQueryChanged;

  /// Invoked when the clear search button is pressed.
  final VoidCallback onClearQuery;

  /// Invoked when `"Start photo triage"` is tapped.
  final VoidCallback onStartPhotoTriage;

  @override
  State<InteractiveApplianceMascot> createState() =>
      _InteractiveApplianceMascotState();
}

class _InteractiveApplianceMascotState extends State<InteractiveApplianceMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceController;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  void _cycleMascot() {
    unawaited(HapticFeedback.mediumImpact());
    setState(() {
      _index = (_index + 1) % _mascotSpecs.length;
    });
    if (!MediaQuery.of(context).disableAnimations) {
      _bounceController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final spec = _mascotSpecs[_index];
    final inputRadius = BorderRadius.circular(t.radiusButton);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: t.accentWash,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.accentBorder, width: 1.0),
        boxShadow: t.ambientShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          // Subtle rounded decorative workshop shapes (zero harsh edges)
          Positioned(
            right: -24,
            top: -28,
            child: IgnorePointer(
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: const Color(0xFFDBEAF9).withValues(alpha: 0.72),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Positioned(
            left: -30,
            bottom: 42,
            child: IgnorePointer(
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0EEFC).withValues(alpha: 0.85),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Warm human header + subtle tap hint pill
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        "What's acting up?",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.screenTitle.copyWith(color: t.inkPrimary),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Material(
                      color: t.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                        side: BorderSide(color: t.accentBorder, width: 1.0),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _cycleMascot,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                AppIcons.refresh,
                                size: 12,
                                color: t.accent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Tap to cycle',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelBold.copyWith(
                                  fontSize: 11,
                                  color: t.accentPressed,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                // Interactive cartoon stage
                Material(
                  type: MaterialType.transparency,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    splashColor: t.accent.withValues(alpha: 0.08),
                    highlightColor: t.accent.withValues(alpha: 0.04),
                    onTap: _cycleMascot,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          AnimatedBuilder(
                            animation: _bounceController,
                            builder: (context, child) {
                              final v = _bounceController.value;
                              final isDone = v >= 0.999;
                              final wobble = isDone
                                  ? 0.0
                                  : math.sin(v * math.pi * 3) *
                                      (1.0 - v) *
                                      0.13;
                              final scale = isDone
                                  ? 1.0
                                  : lerpDouble(
                                      0.88,
                                      1.0,
                                      Curves.elasticOut.transform(v),
                                    )!;
                              final hopY = isDone
                                  ? 0.0
                                  : -7.0 * math.sin(v * math.pi);

                              return Transform.translate(
                                offset: Offset(0, hopY),
                                child: Transform.rotate(
                                  angle: wobble,
                                  child: Transform.scale(
                                    scale: scale,
                                    child: child,
                                  ),
                                ),
                              );
                            },
                            child: Semantics(
                              label:
                                  '${spec.name} cartoon. ${spec.caption} Tap to switch appliance.',
                              image: true,
                              child: SizedBox(
                                width: 92,
                                height: 84,
                                child: CustomPaint(
                                  painter: _BrokenAppliancePainter(
                                    kind: spec.kind,
                                    ink: t.inkPrimary,
                                    accent: t.accent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: t.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: t.accentBorder,
                                  width: 1.0,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: Text(
                                          spec.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: text.labelBold.copyWith(
                                            color: t.accentPressed,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${_index + 1}/${_mascotSpecs.length}',
                                        style: text.monoCaption.copyWith(
                                          fontSize: 11,
                                          color: t.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    spec.caption,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.bodyCompact.copyWith(
                                      color: t.inkPrimary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                // Clean search bar + photo triage action directly below cartoon
                TextField(
                  controller: widget.controller,
                  onChanged: widget.onQueryChanged,
                  textInputAction: TextInputAction.search,
                  cursorColor: t.accent,
                  style: text.body.copyWith(color: t.inkPrimary),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: t.surface,
                    hintText: 'Search symptom (e.g., pankha, bijli, AC)',
                    hintStyle: text.bodyCompact.copyWith(color: t.inkMuted),
                    prefixIcon: Icon(
                      AppIcons.search,
                      size: AppIcons.size,
                      color: t.accent,
                    ),
                    suffixIcon: widget.searchQuery.isNotEmpty
                        ? IconButton(
                            constraints: const BoxConstraints(
                              minWidth: AppSpacing.minTapTarget,
                              minHeight: AppSpacing.minTapTarget,
                            ),
                            tooltip: 'Clear search',
                            onPressed: widget.onClearQuery,
                            icon: Icon(
                              AppIcons.close,
                              size: AppIcons.size,
                              color: t.inkMuted,
                            ),
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: inputRadius,
                      borderSide: BorderSide(color: t.hairline, width: 1.0),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: inputRadius,
                      borderSide: BorderSide(color: t.hairline, width: 1.0),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: inputRadius,
                      borderSide: BorderSide(color: t.accent, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                KineticButton(
                  label: 'Start photo triage',
                  icon: AppIcons.camera,
                  variant: KineticButtonVariant.primary,
                  onPressed: widget.onStartPhotoTriage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrokenAppliancePainter extends CustomPainter {
  const _BrokenAppliancePainter({
    required this.kind,
    required this.ink,
    required this.accent,
  });

  final _MascotKind kind;
  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    // Draw on a normalized 92x84 artboard scaled evenly.
    final sx = size.width / 92.0;
    final sy = size.height / 84.0;
    final scale = math.min(sx, sy);
    canvas.save();
    canvas.translate(
      (size.width - 92.0 * scale) / 2,
      (size.height - 84.0 * scale) / 2,
    );
    canvas.scale(scale, scale);

    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final thinStroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bodyFill = Paint()
      ..color = const Color(0xFFFAFBFD)
      ..style = PaintingStyle.fill;

    final shadowFill = Paint()
      ..color = const Color(0xFFC7DCF7).withValues(alpha: 0.75)
      ..style = PaintingStyle.fill;

    final accentFill = Paint()
      ..color = accent
      ..style = PaintingStyle.fill;

    // Soft grounding ellipse shadow
    canvas.drawOval(
      const Rect.fromLTWH(16, 72, 60, 8),
      shadowFill,
    );

    switch (kind) {
      case _MascotKind.splitAc:
        _paintGrumpyAc(canvas, bodyFill, stroke, thinStroke, accentFill);
        break;
      case _MascotKind.fridge:
        _paintSweatingFridge(canvas, bodyFill, stroke, thinStroke, accentFill);
        break;
      case _MascotKind.washer:
        _paintDizzyWasher(canvas, bodyFill, stroke, thinStroke, accentFill);
        break;
      case _MascotKind.ups:
        _paintSparkingUps(canvas, bodyFill, stroke, thinStroke, accentFill);
        break;
    }

    canvas.restore();
  }

  void _paintBandAid(Canvas canvas, Offset center, double angle) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-11, -4.5, 22, 9),
      const Radius.circular(4.5),
    );
    canvas.drawRRect(
      rect,
      Paint()..color = const Color(0xFFF6C79B),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0xFF9A6310)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawRect(
      const Rect.fromLTWH(-4, -4, 8, 8),
      Paint()..color = const Color(0xFFFDE8D1),
    );
    final dotPaint = Paint()..color = const Color(0xFF9A6310);
    canvas.drawCircle(const Offset(-7, -1.5), 0.9, dotPaint);
    canvas.drawCircle(const Offset(-7, 1.5), 0.9, dotPaint);
    canvas.drawCircle(const Offset(7, -1.5), 0.9, dotPaint);
    canvas.drawCircle(const Offset(7, 1.5), 0.9, dotPaint);

    canvas.restore();
  }

  void _paintDroplet(Canvas canvas, Offset tip, double size, Color fillColor) {
    final path = Path()
      ..moveTo(tip.dx, tip.dy - size)
      ..cubicTo(
        tip.dx + size * 0.72,
        tip.dy - size * 0.1,
        tip.dx + size * 0.65,
        tip.dy + size * 0.55,
        tip.dx,
        tip.dy + size * 0.55,
      )
      ..cubicTo(
        tip.dx - size * 0.65,
        tip.dy + size * 0.55,
        tip.dx - size * 0.72,
        tip.dy - size * 0.1,
        tip.dx,
        tip.dy - size,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _paintGrumpyAc(
    Canvas canvas,
    Paint bodyFill,
    Paint stroke,
    Paint thinStroke,
    Paint accentFill,
  ) {
    // Shiver lines on left & right
    final shiverPaint = Paint()
      ..color = const Color(0xFF60A5FA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      const Rect.fromLTWH(2, 26, 8, 16),
      math.pi * 0.7,
      math.pi * 0.6,
      false,
      shiverPaint,
    );
    canvas.drawArc(
      const Rect.fromLTWH(82, 24, 8, 16),
      -math.pi * 0.3,
      math.pi * 0.6,
      false,
      shiverPaint,
    );

    // Split AC rounded body
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(10, 18, 72, 34),
      const Radius.circular(9),
    );
    canvas.drawRRect(body, bodyFill);
    // Subtle lower shade band
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(11, 39, 70, 12),
        bottomLeft: const Radius.circular(8),
        bottomRight: const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFEAEFF5),
    );
    canvas.drawRRect(body, stroke);

    // Crooked vent louver hanging slightly askew
    canvas.save();
    canvas.translate(46, 46);
    canvas.rotate(0.06);
    final louver = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-27, -2.5, 54, 5),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(louver, Paint()..color = const Color(0xFFDCE3EC));
    canvas.drawRRect(louver, thinStroke);
    canvas.restore();

    // Cute grumpy furrowed eyebrows & squinted eyes
    canvas.drawLine(const Offset(29, 27), const Offset(37, 30), stroke);
    canvas.drawLine(const Offset(63, 27), const Offset(55, 30), stroke);
    canvas.drawArc(
      const Rect.fromLTWH(31, 31, 7, 5),
      math.pi,
      math.pi,
      false,
      thinStroke,
    );
    canvas.drawArc(
      const Rect.fromLTWH(54, 31, 7, 5),
      math.pi,
      math.pi,
      false,
      thinStroke,
    );
    // Wavy chilly frown
    final frown = Path()
      ..moveTo(40, 38)
      ..quadraticBezierTo(43, 35, 46, 38)
      ..quadraticBezierTo(49, 35, 52, 38);
    canvas.drawPath(frown, thinStroke);

    // Tiny status LED
    canvas.drawCircle(const Offset(72, 26), 2.5, accentFill);

    // Miniature band-aid on upper left corner
    _paintBandAid(canvas, const Offset(19, 20), -0.38);

    // Blue water droplet hanging off the crooked louver + second small drop
    _paintDroplet(canvas, const Offset(28, 60), 7.5, const Color(0xFF60A5FA));
    _paintDroplet(canvas, const Offset(62, 65), 4.8, const Color(0xFF93C5FD));
  }

  void _paintSweatingFridge(
    Canvas canvas,
    Paint bodyFill,
    Paint stroke,
    Paint thinStroke,
    Paint accentFill,
  ) {
    // Frost puff escaping from slightly ajar door
    final puffPaint = Paint()..color = const Color(0xFFFAFBFD);
    final puffBorder = Paint()
      ..color = const Color(0xFF93C5FD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(const Offset(72, 46), 7, puffPaint);
    canvas.drawCircle(const Offset(79, 43), 5.5, puffPaint);
    canvas.drawCircle(const Offset(75, 52), 5, puffPaint);
    canvas.drawCircle(const Offset(72, 46), 7, puffBorder);
    canvas.drawCircle(const Offset(79, 43), 5.5, puffBorder);

    // Main tall fridge body
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(24, 9, 40, 62),
      const Radius.circular(8),
    );
    canvas.drawRRect(body, bodyFill);

    // Peek of icy blue interior behind ajar lower door
    canvas.drawRect(
      const Rect.fromLTWH(56, 33, 7, 36),
      Paint()..color = const Color(0xFFDBEAF9),
    );
    canvas.drawRRect(body, stroke);

    // Freezer divider
    canvas.drawLine(const Offset(24, 32), const Offset(64, 32), stroke);

    // Lower door tilted slightly ajar
    canvas.save();
    canvas.translate(24, 32);
    canvas.rotate(-0.08);
    final ajarDoor = RRect.fromRectAndCorners(
      const Rect.fromLTWH(0, 1, 39, 37),
      bottomLeft: const Radius.circular(7),
      bottomRight: const Radius.circular(7),
    );
    canvas.drawRRect(ajarDoor, bodyFill);
    canvas.drawRRect(ajarDoor, stroke);
    // Handle
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(5, 8, 3.5, 13),
        const Radius.circular(2),
      ),
      accentFill,
    );
    canvas.restore();

    // Freezer handle
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(29, 17, 3.5, 9),
        const Radius.circular(2),
      ),
      accentFill,
    );

    // Startled wide eyes & tiny sweat frown on freezer face
    canvas.drawCircle(const Offset(40, 19), 3.0, Paint()..color = ink);
    canvas.drawCircle(const Offset(53, 19), 3.0, Paint()..color = ink);
    canvas.drawCircle(
      const Offset(39, 18),
      1.0,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      const Offset(52, 18),
      1.0,
      Paint()..color = Colors.white,
    );
    canvas.drawOval(const Rect.fromLTWH(43.5, 23.5, 6, 4.5), thinStroke);

    // Sweat droplets
    _paintDroplet(canvas, const Offset(16, 23), 6.2, const Color(0xFF60A5FA));
    _paintDroplet(canvas, const Offset(72, 20), 4.6, const Color(0xFF93C5FD));

    // Tiny rattle lines on bottom left
    final rattlePaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(14, 52), const Offset(19, 50), rattlePaint);
    canvas.drawLine(const Offset(13, 58), const Offset(19, 57), rattlePaint);
  }

  void _paintDizzyWasher(
    Canvas canvas,
    Paint bodyFill,
    Paint stroke,
    Paint thinStroke,
    Paint accentFill,
  ) {
    // Motion swoosh lines around washer
    final swoosh = Paint()
      ..color = const Color(0xFF60A5FA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      const Rect.fromLTWH(11, 24, 10, 26),
      math.pi * 0.65,
      math.pi * 0.7,
      false,
      swoosh,
    );
    canvas.drawArc(
      const Rect.fromLTWH(71, 24, 10, 26),
      -math.pi * 0.35,
      math.pi * 0.7,
      false,
      swoosh,
    );

    // Cabinet
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(21, 11, 50, 60),
      const Radius.circular(9),
    );
    canvas.drawRRect(body, bodyFill);
    canvas.drawRRect(body, stroke);

    // Control panel divider
    canvas.drawLine(const Offset(21, 24), const Offset(71, 24), stroke);
    // Soap drawer + crooked dial + button
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(26, 15.5, 13, 5),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFFDCE3EC),
    );
    canvas.drawCircle(const Offset(53, 17.5), 3.6, accentFill);
    canvas.drawCircle(
      const Offset(63, 17.5),
      2.2,
      Paint()..color = const Color(0xFFF59E0B),
    );

    // Big drum porthole
    const center = Offset(46, 47);
    canvas.drawCircle(center, 16.5, Paint()..color = const Color(0xFFEBF3FC));
    // Sloshing water inside drum
    final water = Path()
      ..moveTo(31, 49)
      ..quadraticBezierTo(38, 43, 46, 49)
      ..quadraticBezierTo(54, 54, 61, 48)
      ..lineTo(61, 55)
      ..arcToPoint(
        const Offset(31, 55),
        radius: const Radius.circular(16.5),
      )
      ..close();
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: 16)),
    );
    canvas.drawPath(water, Paint()..color = const Color(0xFFBFDBFE));
    canvas.restore();
    canvas.drawCircle(center, 16.5, stroke);

    // Two cute swirly dizzy eyes inside drum
    _drawSpiral(canvas, const Offset(40, 44), 4.5, thinStroke);
    _drawSpiral(canvas, const Offset(52, 44), 4.5, thinStroke);
    // Wobble mouth
    final mouth = Path()
      ..moveTo(41, 53)
      ..quadraticBezierTo(46, 56, 51, 53);
    canvas.drawPath(mouth, thinStroke);

    // Floating soap bubbles
    final bubbleFill = Paint()..color = const Color(0xFFFFFFFF);
    final bubbleStroke = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(const Offset(75, 16), 4.0, bubbleFill);
    canvas.drawCircle(const Offset(75, 16), 4.0, bubbleStroke);
    canvas.drawCircle(const Offset(16, 17), 3.0, bubbleFill);
    canvas.drawCircle(const Offset(16, 17), 3.0, bubbleStroke);
  }

  void _drawSpiral(Canvas canvas, Offset center, double maxR, Paint paint) {
    final path = Path();
    const steps = 18;
    for (var i = 0; i <= steps; i++) {
      final frac = i / steps;
      final angle = frac * math.pi * 3.2;
      final r = frac * maxR;
      final pt = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(path, paint);
  }

  void _paintSparkingUps(
    Canvas canvas,
    Paint bodyFill,
    Paint stroke,
    Paint thinStroke,
    Paint accentFill,
  ) {
    // UPS chassis body
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(16, 20, 56, 48),
      const Radius.circular(10),
    );
    canvas.drawRRect(body, bodyFill);
    // Top subtle vent strip
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(17, 21, 54, 11),
        topLeft: const Radius.circular(9),
        topRight: const Radius.circular(9),
      ),
      Paint()..color = const Color(0xFFEAEFF5),
    );
    canvas.drawRRect(body, stroke);

    // Little feet
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(23, 68, 9, 4),
        const Radius.circular(2),
      ),
      accentFill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(56, 68, 9, 4),
        const Radius.circular(2),
      ),
      accentFill,
    );

    // Vent lines + blinking amber LED
    canvas.drawLine(const Offset(24, 26.5), const Offset(39, 26.5), thinStroke);
    canvas.drawCircle(
      const Offset(62, 26.5),
      3.0,
      Paint()..color = const Color(0xFFD97706),
    );

    // Grumpy side-eye brows & eyes
    canvas.drawLine(const Offset(29, 39), const Offset(37, 42), stroke);
    canvas.drawLine(const Offset(59, 39), const Offset(51, 42), stroke);
    canvas.drawCircle(const Offset(35, 46), 2.8, Paint()..color = ink);
    canvas.drawCircle(const Offset(53, 46), 2.8, Paint()..color = ink);
    // Grumpy flat-angled mouth
    canvas.drawLine(const Offset(39, 56), const Offset(49, 54.5), thinStroke);

    // Band-aid on lower left corner
    _paintBandAid(canvas, const Offset(25, 62), 0.28);

    // Playful cartoon amber lightning zig-zag sparking from top-right
    final bolt = Path()
      ..moveTo(74, 8)
      ..lineTo(65, 21)
      ..lineTo(73, 21)
      ..lineTo(67, 34)
      ..lineTo(80, 18)
      ..lineTo(72, 18)
      ..close();
    canvas.drawPath(bolt, Paint()..color = const Color(0xFFF59E0B));
    canvas.drawPath(
      bolt,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );
    // Tiny spark ticks
    final sparkPaint = Paint()
      ..color = const Color(0xFFD97706)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(80, 10), const Offset(84, 7), sparkPaint);
    canvas.drawLine(const Offset(83, 24), const Offset(87, 25), sparkPaint);
  }

  @override
  bool shouldRepaint(covariant _BrokenAppliancePainter oldDelegate) {
    return oldDelegate.kind != kind ||
        oldDelegate.ink != ink ||
        oldDelegate.accent != accent;
  }
}
