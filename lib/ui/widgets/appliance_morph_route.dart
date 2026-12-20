import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'appliance_glyph.dart';
import 'kinetic_press_shell.dart';

/// Deliberate, clearly readable 3-stage morphing route transition:
///
/// 1. **Shrink (`0.00 -> 0.28`, `Curves.easeInOutCubic`):** Compresses from the
///    tapped card's screen [originRect] into a centered `96x96` Cobalt Blue
///    (`#0175C2`) squircle (`BorderRadius.circular(28)`) while fading out any
///    optional [originLabel].
/// 2. **Turn Into Appliance & Hold (`0.28 -> 0.64`):**
///    - `0.28 -> 0.46`: Pops the custom [ApplianceGlyph] in (`Curves.easeOutBack`,
///      `0.55 -> 1.12 -> 1.0`) and fires `unawaited(HapticFeedback.mediumImpact())`.
///    - `0.46 -> 0.64`: Holds the crisp appliance silhouette clearly readable in
///      the center before expanding.
/// 3. **Expand (`0.64 -> 1.00`, `Curves.easeInOutCubic`):** Expands the `96x96`
///    squircle smoothly to full screen (`28 -> 0` radius, `#0175C2 -> canvas`)
///    while fading the destination page in (`0.76 -> 1.00`) inside an
///    [OverflowBox] so zero intermediate overflow occurs.
///
/// Strictly finite (`850ms` forward / `520ms` reverse) so `tester.pumpAndSettle()`
/// terminates cleanly with zero infinite controllers.
class ApplianceMorphRoute<T> extends PageRouteBuilder<T> {
  /// Creates an `850ms` 3-stage morphing transition route.
  ApplianceMorphRoute({
    required WidgetBuilder builder,
    required this.appliance,
    this.originRect,
    this.originColor = const Color(0xFFFFFFFF),
    this.originRadius = 16.0,
    this.originLabel,
  }) : super(
          transitionDuration: const Duration(milliseconds: 850),
          reverseTransitionDuration: const Duration(milliseconds: 520),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return _MorphTransitionView(
              animation: animation,
              appliance: appliance,
              originRect: originRect,
              originColor: originColor,
              originRadius: originRadius,
              originLabel: originLabel,
              child: child,
            );
          },
        );

  /// Geometric silhouette held during Stage 2.
  final ApplianceKind appliance;

  /// Screen-space rectangle of the tapped card/button (falls back safely if null).
  final Rect? originRect;

  /// Starting surface color of the tapped card/button.
  final Color originColor;

  /// Starting corner radius of the tapped card/button.
  final double originRadius;

  /// Optional label faded out cleanly as the origin card contracts in Stage 1.
  final String? originLabel;
}

class _MorphTransitionView extends StatefulWidget {
  const _MorphTransitionView({
    required this.animation,
    required this.appliance,
    required this.originRect,
    required this.originColor,
    required this.originRadius,
    required this.originLabel,
    required this.child,
  });

  final Animation<double> animation;
  final ApplianceKind appliance;
  final Rect? originRect;
  final Color originColor;
  final double originRadius;
  final String? originLabel;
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
        widget.animation.value >= 0.28) {
      _firedHaptic = true;
      unawaited(HapticFeedback.mediumImpact());
    } else if (widget.animation.value < 0.08) {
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
    final text = context.appText;
    final screenSize = MediaQuery.sizeOf(context);
    final screenRect = Offset.zero & screenSize;
    final badgeRect = Rect.fromCenter(
      center: screenSize.center(Offset.zero),
      width: 96,
      height: 96,
    );
    final startRect = widget.originRect ??
        Rect.fromCenter(
          center: screenSize.center(Offset.zero),
          width: 156,
          height: 112,
        );

    return AnimatedBuilder(
      animation: widget.animation,
      child: widget.child,
      builder: (context, child) {
        final v = widget.animation.value;
        if (v >= 0.999) {
          return child!;
        }

        final Rect currentRect;
        final double currentRadius;
        final Color currentColor;
        double labelOpacity = 0.0;
        double glyphOpacity = 0.0;
        double glyphScale = 0.55;
        double contentOpacity = 0.0;
        double backdropOpacity = 0.0;

        if (v < 0.28) {
          // Stage 1 (0.00 -> 0.28): Shrink card into 96x96 Cobalt Blue squircle.
          final local = Curves.easeInOutCubic.transform(
            (v / 0.28).clamp(0.0, 1.0),
          );
          currentRect = Rect.lerp(startRect, badgeRect, local)!;
          currentRadius = lerpDouble(widget.originRadius, 28.0, local)!;
          currentColor = Color.lerp(widget.originColor, t.accent, local)!;
          labelOpacity = (1.0 - (v / 0.20)).clamp(0.0, 1.0);
          backdropOpacity = local * 0.34;
        } else if (v < 0.64) {
          // Stage 2 (0.28 -> 0.64): Pop appliance glyph (0.28 -> 0.46) & hold (0.46 -> 0.64).
          currentRect = badgeRect;
          currentRadius = 28.0;
          currentColor = t.accent;
          backdropOpacity = 0.34;

          if (v < 0.46) {
            final local = ((v - 0.28) / 0.18).clamp(0.0, 1.0);
            final pop = Curves.easeOutBack.transform(local);
            glyphOpacity = (local * 2.4).clamp(0.0, 1.0);
            glyphScale = lerpDouble(0.55, 1.0, pop)!;
          } else {
            // Deliberate crystal-clear hold so the user sees the appliance badge.
            glyphOpacity = 1.0;
            glyphScale = 1.0;
          }
        } else {
          // Stage 3 (0.64 -> 1.00): Expand squircle to full screen & reveal destination.
          final raw = ((v - 0.64) / 0.36).clamp(0.0, 1.0);
          final local = Curves.easeInOutCubic.transform(raw);
          currentRect = Rect.lerp(badgeRect, screenRect, local)!;
          currentRadius = lerpDouble(28.0, 0.0, local)!;
          currentColor = Color.lerp(t.accent, t.canvas, local)!;
          glyphOpacity = (1.0 - raw * 3.2).clamp(0.0, 1.0);
          glyphScale = lerpDouble(1.0, 1.18, local)!;
          contentOpacity = ((v - 0.76) / 0.24).clamp(0.0, 1.0);
          backdropOpacity = lerpDouble(0.34, 1.0, local)!;
        }

        final showBadgeShadow = v >= 0.20 && v <= 0.78;
        final labelInk =
            Color.lerp(t.inkPrimary, t.onAccent, (v / 0.20).clamp(0.0, 1.0))!;

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            IgnorePointer(
              child: ColoredBox(
                color: t.inkPrimary.withValues(alpha: backdropOpacity * 0.42),
              ),
            ),
            Positioned.fromRect(
              rect: currentRect,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: currentColor,
                  borderRadius: BorderRadius.circular(currentRadius),
                  boxShadow: showBadgeShadow
                      ? <BoxShadow>[
                          BoxShadow(
                            color: t.accentEdge.withValues(alpha: 0.45),
                            blurRadius: 0,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(currentRadius),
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
                      if (labelOpacity > 0.0 &&
                          widget.originLabel != null &&
                          widget.originLabel!.isNotEmpty)
                        IgnorePointer(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Opacity(
                                opacity: labelOpacity,
                                child: Text(
                                  widget.originLabel!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.cardTitle.copyWith(
                                    color: widget.originColor == t.accent
                                        ? t.onAccent
                                        : labelInk,
                                  ),
                                ),
                              ),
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
                                  size: 52,
                                  color: t.onAccent,
                                  strokeWidth: 2.5,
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
/// [destinationBuilder] via the `850ms` 3-stage [ApplianceMorphRoute].
///
/// Set [show3DLip] to `true` on standalone cards and launcher tiles to wrap
/// them in [KineticPressShell]'s physical `4px` 3D press-down mechanic.
class ApplianceMorphTile extends StatefulWidget {
  /// Creates a morphing appliance tile.
  const ApplianceMorphTile({
    super.key,
    required this.appliance,
    required this.destinationBuilder,
    required this.child,
    this.originColor = const Color(0xFFFFFFFF),
    this.originRadius = 16.0,
    this.originLabel,
    this.borderRadius,
    this.splashColor,
    this.highlightColor,
    this.show3DLip = false,
    this.pressedColor,
    this.lipColor,
    this.borderColor,
    this.borderWidth = 1.5,
    this.enablePressScale = true,
  });

  /// Appliance silhouette morphed and held during Stage 2.
  final ApplianceKind appliance;

  /// Builds the destination screen pushed via [ApplianceMorphRoute].
  final WidgetBuilder destinationBuilder;

  /// Visual card/row content rendered inside this tile.
  final Widget child;

  /// Starting fill color for Stage 1 contraction (and face fill when [show3DLip]).
  final Color originColor;

  /// Starting corner radius for Stage 1 contraction.
  final double originRadius;

  /// Optional label faded out during Stage 1 contraction.
  final String? originLabel;

  /// Optional ink-splash clip radius (defaults to [originRadius]).
  final BorderRadius? borderRadius;

  /// Optional custom splash tint.
  final Color? splashColor;

  /// Optional custom highlight tint.
  final Color? highlightColor;

  /// Enables physical `4px` 3D bottom lip via [KineticPressShell].
  final bool show3DLip;

  /// Pressed top-face color when [show3DLip] is true.
  final Color? pressedColor;

  /// Bottom 3D lip color when [show3DLip] is true.
  final Color? lipColor;

  /// Top-face border color when [show3DLip] is true.
  final Color? borderColor;

  /// Top-face border thickness when [show3DLip] is true.
  final double borderWidth;

  /// Applies subtle press depression when [show3DLip] is false.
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
    Navigator.of(context).push(
      ApplianceMorphRoute<void>(
        appliance: widget.appliance,
        originRect: _captureOriginRect(),
        originColor: widget.originColor,
        originRadius: widget.originRadius,
        originLabel: widget.originLabel,
        builder: widget.destinationBuilder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius =
        widget.borderRadius ?? BorderRadius.circular(widget.originRadius);

    if (widget.show3DLip) {
      return KeyedSubtree(
        key: _anchorKey,
        child: KineticPressShell(
          onTap: _launch,
          faceColor: widget.originColor,
          pressedFaceColor: widget.pressedColor ?? t.surfaceRecessed,
          lipColor: widget.lipColor ?? const Color(0xFFC5CCD6),
          borderRadius: radius,
          border: BorderSide(
            color: widget.borderColor ?? t.hairline,
            width: widget.borderWidth,
          ),
          lipHeight: 4.0,
          fullWidth: true,
          splashColor: widget.splashColor ?? t.accent.withValues(alpha: 0.12),
          highlightColor:
              widget.highlightColor ?? t.inkPrimary.withValues(alpha: 0.05),
          child: widget.child,
        ),
      );
    }

    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 85);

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
          onTap: () {
            unawaited(HapticFeedback.mediumImpact());
            _launch();
          },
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
