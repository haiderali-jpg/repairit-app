import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../theme/repairit_tokens.dart';

/// Freeze-and-Pinpoint photo review canvas allowing the user to tap or drag
/// directly on a captured photo to mark the broken component.
///
/// Plays a **strictly finite `400ms` drop/ripple animation** whenever the
/// marker is placed (zero infinite idle loops so `tester.pumpAndSettle()`
/// terminates cleanly).
class PinpointPhotoCanvas extends StatefulWidget {
  /// Creates a pinpoint review canvas.
  const PinpointPhotoCanvas({
    super.key,
    required this.photoPath,
    required this.normalizedPoint,
    required this.onPointChanged,
    this.height = 228,
  });

  /// Local path to the captured or selected photo.
  final String photoPath;

  /// Normalized `[0..1, 0..1]` pinpoint coordinates, or null if unmarked.
  final Offset? normalizedPoint;

  /// Callback fired when the user places, drags, or clears the pinpoint.
  final ValueChanged<Offset?> onPointChanged;

  /// Height of the review canvas in logical pixels.
  final double height;

  @override
  State<PinpointPhotoCanvas> createState() => _PinpointPhotoCanvasState();
}

class _PinpointPhotoCanvasState extends State<PinpointPhotoCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dropController;

  @override
  void initState() {
    super.initState();
    _dropController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _dropController.dispose();
    super.dispose();
  }

  Offset _normalize(Offset local, Size size) {
    final dx = size.width > 0 ? (local.dx / size.width).clamp(0.06, 0.94) : 0.5;
    final dy =
        size.height > 0 ? (local.dy / size.height).clamp(0.08, 0.92) : 0.5;
    return Offset(dx, dy);
  }

  void _placeAt(Offset local, Size size, {required bool animate}) {
    final normalized = _normalize(local, size);
    widget.onPointChanged(normalized);
    if (animate) {
      unawaited(HapticFeedback.lightImpact());
      if (!MediaQuery.of(context).disableAnimations) {
        _dropController.forward(from: 0.0);
      } else {
        _dropController.value = 1.0;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final radius = BorderRadius.circular(20.0);

    File? photoFile;
    if (widget.photoPath.trim().isNotEmpty) {
      try {
        final candidate = File(widget.photoPath.trim());
        if (candidate.existsSync()) {
          photoFile = candidate;
        }
      } on FileSystemException {
        photoFile = null;
      }
    }

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: double.infinity,
        height: widget.height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            final point = widget.normalizedPoint;

            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ColoredBox(color: t.instrumentSurface),
                if (photoFile != null)
                  Image.file(
                    photoFile,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _MissingPhotoPlaceholder(
                      tokens: t,
                      text: text,
                    ),
                  )
                else
                  _MissingPhotoPlaceholder(tokens: t, text: text),
                // Interactive tap / drag layer for pinpoint reticle placement
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) =>
                      _placeAt(details.localPosition, size, animate: true),
                  onPanUpdate: (details) =>
                      _placeAt(details.localPosition, size, animate: false),
                  child: const SizedBox.expand(),
                ),
                // Animated finite pinpoint reticle
                if (point != null)
                  IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _dropController,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _PinpointReticlePainter(
                            center: Offset(
                              point.dx * size.width,
                              point.dy * size.height,
                            ),
                            progress: _dropController.value,
                            ringColor: const Color(0xFFFFFFFF),
                            coreColor: t.dangerCta,
                          ),
                        );
                      },
                    ),
                  ),
                // Calm overlay hint or clear pill
                Positioned(
                  left: AppSpacing.sm,
                  right: AppSpacing.sm,
                  bottom: AppSpacing.sm,
                  child: Row(
                    children: <Widget>[
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xCC181C22),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            point == null
                                ? 'Tap photo to mark broken part'
                                : 'Part marked — drag to adjust',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelBold.copyWith(
                              color: const Color(0xFFF4F7FA),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      if (point != null) ...<Widget>[
                        const SizedBox(width: AppSpacing.sm),
                        Material(
                          color: const Color(0xE6181C22),
                          shape: const StadiumBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              unawaited(HapticFeedback.selectionClick());
                              widget.onPointChanged(null);
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: AppSpacing.minTapTarget,
                                minWidth: AppSpacing.minTapTarget,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                ),
                                child: Center(
                                  child: Text(
                                    'Clear pin',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.labelBold.copyWith(
                                      color: const Color(0xFFFFFFFF),
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MissingPhotoPlaceholder extends StatelessWidget {
  const _MissingPhotoPlaceholder({
    required this.tokens,
    required this.text,
  });

  final RepairItTokens tokens;
  final AppTypography text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            AppIcons.imageOff,
            size: 28,
            color: tokens.instrumentInkMuted,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Photo preview unavailable',
            style: text.bodyCompact.copyWith(color: tokens.instrumentInkMuted),
          ),
        ],
      ),
    );
  }
}

class _PinpointReticlePainter extends CustomPainter {
  const _PinpointReticlePainter({
    required this.center,
    required this.progress,
    required this.ringColor,
    required this.coreColor,
  });

  final Offset center;
  final double progress;
  final Color ringColor;
  final Color coreColor;

  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    final isSettled = progress >= 0.999;

    // Finite expanding ripple shown only during the 400ms drop.
    if (!isSettled) {
      final rippleRadius = 12.0 + (34.0 * eased);
      final rippleAlpha = (1.0 - eased) * 0.65;
      canvas.drawCircle(
        center,
        rippleRadius,
        Paint()
          ..color = ringColor.withValues(alpha: rippleAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    // Subtle drop scale during initial placement
    final scale = isSettled ? 1.0 : (1.38 - (0.38 * eased));
    final outerRadius = 15.0 * scale;
    final coreRadius = 6.0 * scale;

    canvas.drawCircle(
      center,
      outerRadius + 2,
      Paint()
        ..color = const Color(0x66000000)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    canvas.drawCircle(
      center,
      coreRadius,
      Paint()..color = coreColor,
    );
    canvas.drawCircle(
      center,
      coreRadius,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _PinpointReticlePainter oldDelegate) {
    return oldDelegate.center != center ||
        oldDelegate.progress != progress ||
        oldDelegate.ringColor != ringColor ||
        oldDelegate.coreColor != coreColor;
  }
}

/// Compact `60x60dp` rounded thumbnail showing the scanned photo and optional
/// pinpoint marker. Tapping opens an interactive zoom viewer dialog.
class PinpointThumbnail extends StatelessWidget {
  /// Creates a tappable pinpoint thumbnail.
  const PinpointThumbnail({
    super.key,
    required this.photoPath,
    this.normalizedPoint,
    this.size = 60,
  });

  /// Local image path.
  final String photoPath;

  /// Optional normalized pinpoint coordinate `[0..1, 0..1]`.
  final Offset? normalizedPoint;

  /// Square bounding dimension (`60dp` default).
  final double size;

  void _openZoomViewer(BuildContext context, File file) {
    unawaited(HapticFeedback.selectionClick());
    unawaited(
      showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: const Color(0xFF121417),
            insetPadding: const EdgeInsets.all(AppSpacing.lg),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: <Widget>[
                AspectRatio(
                  aspectRatio: 1.0,
                  child: InteractiveViewer(
                    maxScale: 4.0,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return Stack(
                          fit: StackFit.expand,
                          children: <Widget>[
                            Image.file(file, fit: BoxFit.contain),
                            if (normalizedPoint != null)
                              IgnorePointer(
                                child: CustomPaint(
                                  painter: _PinpointReticlePainter(
                                    center: Offset(
                                      normalizedPoint!.dx *
                                          constraints.maxWidth,
                                      normalizedPoint!.dy *
                                          constraints.maxHeight,
                                    ),
                                    progress: 1.0,
                                    ringColor: const Color(0xFFFFFFFF),
                                    coreColor: const Color(0xFFC53030),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                Positioned(
                  top: AppSpacing.sm,
                  right: AppSpacing.sm,
                  child: IconButton(
                    constraints: const BoxConstraints(
                      minWidth: AppSpacing.minTapTarget,
                      minHeight: AppSpacing.minTapTarget,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xB3121417),
                      foregroundColor: const Color(0xFFFFFFFF),
                    ),
                    tooltip: 'Close preview',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(AppIcons.close, size: 20),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    File? file;
    try {
      final candidate = File(photoPath.trim());
      if (photoPath.trim().isNotEmpty && candidate.existsSync()) {
        file = candidate;
      }
    } on FileSystemException {
      file = null;
    }

    if (file == null) return const SizedBox.shrink();

    final radius = BorderRadius.circular(14.0);
    final validFile = file;

    return Semantics(
      button: true,
      label: 'View scanned photo',
      child: Material(
        color: t.surfaceRecessed,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openZoomViewer(context, validFile),
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Image.file(validFile, fit: BoxFit.cover),
                if (normalizedPoint != null)
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _PinpointReticlePainter(
                        center: Offset(
                          normalizedPoint!.dx * size,
                          normalizedPoint!.dy * size,
                        ),
                        progress: 1.0,
                        ringColor: const Color(0xFFFFFFFF),
                        coreColor: t.dangerCta,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
