import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/repairit_tokens.dart';
import 'appliance_glyph.dart';

/// Signature 3-stage morphing route transition inspired by hardware launchers:
///
/// 1. **Stage 1 (`0.00–0.32`, `Curves.easeInOutCubic`):** Shrinks from the
///    tapped card's screen [originRect] into a centered `84x84` Electric Orange
///    (`#FF5500`) squircle (`BorderRadius.circular(24)`).
/// 2. **Stage 2 (`0.32–0.58`, `Curves.easeOutBack`):** Pops the custom
///    [ApplianceGlyph] silhouette in (`0.6 -> 1.15 -> 1.0`) and triggers
///    `unawaited(HapticFeedback.mediumImpact())` once.
/// 3. **Stage 3 (`0.58–1.00`, `Curves.easeInOutCubic`):** Expands the squircle
///    to fill the screen (`24 -> 0` radius, `#FF5500 -> canvas`) while
///    cross-fading the destination page in without intermediate overflow.
///
/// Strictly finite (`380ms` forward / `280ms` reverse) so `tester.pumpAndSettle()`
/// always terminates cleanly.
class ApplianceMorphRoute<T> extends PageRouteBuilder<T> {
  /// Creates a 3-stage morphing transition route.
  ApplianceMorphRoute({
    required WidgetBuilder builder,
    required this.appliance,
    this.originRect,
    this.originColor = const Color(0xFFFFFFFF),
    this.originRadius = 16.0,
  }) : super(
          transitionDuration: const Duration(milliseconds: 380),
          reverseTransitionDuration: const Duration(milliseconds: 280),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return _MorphTransitionView(
              animation: animation,
              appliance: appliance,
              originRect: originRect,
              originColor: originColor,
              originRadius: originRadius,
              child: child,
            );
          },
        );

  /// Geometric silhouette revealed during Stage 2.
  final ApplianceKind appliance;

  /// Screen-space rectangle of the tapped card/button (falls back safely if null).
  final Rect? originRect;

  /// Starting surface color of the tapped card/button.
  final Color originColor;

  /// Starting corner radius of the tapped card/button.
  final double originRadius;
}

class _MorphTransitionView extends StatefulWidget {
  const _MorphTransitionView({
    required this.animation,
    required this.appliance,
    required this.originRect,
    required this.originColor,
    required this.originRadius,
    required this.child,
  });

  final Animation<double> animation;
  final ApplianceKind appliance;
  final Rect? originRect;
  final Color originColor;
  final double originRadius;
  final Widget child;

  @override
  State<_MorphTransitionView> createState() => _MorphTransitionViewState();
}

class _MorphTransitionViewState extends State<_MorphTransitionView> {
  bool _firedHaptic = false;

  @override
  void initState() {
    super.initState();
    widget.animation.addListener(_handleTick);
  }

  @override
  void didUpdateWidget(covariant _MorphTransitionView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      oldWidget.animation.removeListener(_handleTick);
      widget.animation.addListener(_handleTick);
      _firedHaptic = false;
    }
  }

  void _handleTick() {
    if (!_firedHaptic &&
        widget.animation.status == AnimationStatus.forward &&
        widget.animation.value >= 0.32) {
      _firedHaptic = true;
      unawaited(HapticFeedback.mediumImpact());
    } else if (widget.animation.value < 0.1) {
      _firedHaptic = false;
    }
  }

  @override
  void dispose() {
    widget.animation.removeListener(_handleTick);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) {
      return widget.child;
    }

    final t = context.tokens;
    final screenSize = MediaQuery.sizeOf(context);
    final screenRect = Offset.zero & screenSize;
    final badgeRect = Rect.fromCenter(
      center: screenSize.center(Offset.zero),
      width: 84,
      height: 84,
    );
    final startRect = widget.originRect ??
        Rect.fromCenter(
          center: screenSize.center(Offset.zero),
          width: 140,
          height: 96,
        );

    return AnimatedBuilder(
      animation: widget.animation,
      child: widget.child,
      builder: (context, child) {
        final v = widget.animation.value;
        if (v >= 0.999) {
          return child!;
        }

        // Compute stage-dependent Rect, Radius, Fill Color, Glyph, and Content Opacity.
        final Rect currentRect;
        final double currentRadius;
        final Color currentColor;
        double glyphOpacity = 0.0;
        double glyphScale = 0.6;
        double contentOpacity = 0.0;
        double backdropOpacity = 0.0;

        if (v < 0.32) {
          // Stage 1: Shrink origin card into centered 84x84 Electric Orange squircle.
          final local = Curves.easeInOutCubic.transform(
            (v / 0.32).clamp(0.0, 1.0),
          );
          currentRect = Rect.lerp(startRect, badgeRect, local)!;
          currentRadius = lerpDouble(widget.originRadius, 24.0, local)!;
          currentColor = Color.lerp(widget.originColor, t.accent, local)!;
          backdropOpacity = local * 0.28;
        } else if (v < 0.58) {
          // Stage 2: Hold 84x84 orange badge and pop the appliance glyph in.
          final local = ((v - 0.32) / 0.26).clamp(0.0, 1.0);
          final pop = Curves.easeOutBack.transform(local);
          currentRect = badgeRect;
          currentRadius = 24.0;
          currentColor = t.accent;
          glyphOpacity = (local * 2.2).clamp(0.0, 1.0);
          glyphScale = lerpDouble(0.6, 1.0, pop)!;
          backdropOpacity = 0.28;
        } else {
          // Stage 3: Expand squircle to full screen & cross-fade destination in.
          final raw = ((v - 0.58) / 0.42).clamp(0.0, 1.0);
          final local = Curves.easeInOutCubic.transform(raw);
          currentRect = Rect.lerp(badgeRect, screenRect, local)!;
          currentRadius = lerpDouble(24.0, 0.0, local)!;
          currentColor = Color.lerp(t.accent, t.canvas, local)!;
          glyphOpacity = (1.0 - raw * 3.0).clamp(0.0, 1.0);
          glyphScale = lerpDouble(1.0, 1.2, local)!;
          contentOpacity = ((raw - 0.18) / 0.82).clamp(0.0, 1.0);
          backdropOpacity = lerpDouble(0.28, 1.0, local)!;
        }

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            IgnorePointer(
              child: ColoredBox(
                color: t.inkPrimary.withValues(alpha: backdropOpacity * 0.35),
              ),
            ),
            Positioned.fromRect(
              rect: currentRect,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(currentRadius),
                child: ColoredBox(
                  color: currentColor,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      if (contentOpacity > 0.0)
                        Opacity(
                          opacity: contentOpacity,
                          child: OverflowBox(
                            alignment: Alignment.center,
                            minWidth: screenSize.width,
                            maxWidth: screenSize.width,
                            minHeight: screenSize.height,
                            maxHeight: screenSize.height,
                            child: SizedBox(
                              width: screenSize.width,
                              height: screenSize.height,
                              child: child,
                            ),
                          ),
                        ),
                      if (glyphOpacity > 0.0)
                        IgnorePointer(
                          child: Center(
                            child: Opacity(
                              opacity: glyphOpacity,
                              child: Transform.scale(
                                scale: glyphScale,
                                child: ApplianceGlyph(
                                  kind: widget.appliance,
                                  size: 44,
                                  color: t.onAccent,
                                  strokeWidth: 2.3,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Interactive wrapper that measures its screen-space [Rect] and launches
/// [destinationBuilder] via the 3-stage [ApplianceMorphRoute].
///
/// Always wraps its [InkWell] inside a transparent [Material] so decorated
/// cards never throw ink-splash assertions and `tester.tap()` fires reliably.
class ApplianceMorphTile extends StatefulWidget {
  /// Creates a morphing appliance tile.
  const ApplianceMorphTile({
    super.key,
    required this.appliance,
    required this.destinationBuilder,
    required this.child,
    this.originColor = const Color(0xFFFFFFFF),
    this.originRadius = 16.0,
    this.borderRadius,
    this.splashColor,
    this.highlightColor,
    this.enablePressScale = true,
  });

  /// Appliance silhouette morphed during Stage 2.
  final ApplianceKind appliance;

  /// Builds the destination screen pushed via [ApplianceMorphRoute].
  final WidgetBuilder destinationBuilder;

  /// Visual card/row content rendered inside this tile.
  final Widget child;

  /// Starting fill color for Stage 1 contraction.
  final Color originColor;

  /// Starting corner radius for Stage 1 contraction.
  final double originRadius;

  /// Optional ink-splash clip radius (defaults to [originRadius]).
  final BorderRadius? borderRadius;

  /// Optional custom splash tint.
  final Color? splashColor;

  /// Optional custom highlight tint.
  final Color? highlightColor;

  /// Applies subtle `0.975` hardware depression on press (`80ms`).
  final bool enablePressScale;

  @override
  State<ApplianceMorphTile> createState() => _ApplianceMorphTileState();
}

class _ApplianceMorphTileState extends State<ApplianceMorphTile> {
  final GlobalKey _anchorKey = GlobalKey();
  bool _isPressed = false;

  Rect? _captureOriginRect() {
    final renderObject = _anchorKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.attached) return null;
    if (!renderObject.hasSize || renderObject.size.isEmpty) return null;
    final offset = renderObject.localToGlobal(Offset.zero);
    return offset & renderObject.size;
  }

  void _setPressed(bool value) {
    if (!mounted || _isPressed == value) return;
    setState(() => _isPressed = value);
  }

  void _launch() {
    unawaited(HapticFeedback.lightImpact());
    Navigator.of(context).push(
      ApplianceMorphRoute<void>(
        appliance: widget.appliance,
        originRect: _captureOriginRect(),
        originColor: widget.originColor,
        originRadius: widget.originRadius,
        builder: widget.destinationBuilder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius =
        widget.borderRadius ?? BorderRadius.circular(widget.originRadius);
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 80);

    final interactive = KeyedSubtree(
      key: _anchorKey,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          splashColor: widget.splashColor ?? t.accent.withValues(alpha: 0.10),
          highlightColor:
              widget.highlightColor ?? t.inkPrimary.withValues(alpha: 0.05),
          onHighlightChanged: widget.enablePressScale ? _setPressed : null,
          onTap: _launch,
          child: widget.child,
        ),
      ),
    );

    if (!widget.enablePressScale) return interactive;

    return AnimatedScale(
      scale: _isPressed ? 0.975 : 1.0,
      duration: duration,
      curve: Curves.easeOutCubic,
      child: interactive,
    );
  }
}
