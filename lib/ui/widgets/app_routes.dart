import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/repairit_tokens.dart';
import 'appliance_glyph.dart';
import 'kinetic_press_shell.dart';

/// Swell-from-inside transition used **only** when launching a category screen
/// from a Home appliance grid tile (`420ms` forward / `300ms` reverse,
/// `Curves.easeOutExpo`).
///
/// **Zero clipped/sliced text guarantee:**
/// - `0.00 -> 0.55`: Swells a clean rounded surface container from the tapped
///   tile's exact screen [originRect] to full screen, displaying ONLY the
///   centered [ApplianceGlyph] (fading out smoothly `0.40 -> 0.58`). Destination
///   text is NOT rendered or clipped inside the narrow expanding box.
/// - `0.55 -> 1.00`: Once the container has opened to full width, the full-size
///   destination page fades and settles in smoothly (`Offset(0, 0.025) -> zero`).
///
/// Strictly finite so `tester.pumpAndSettle()` terminates cleanly.
class ApplianceSwellRoute<T> extends PageRouteBuilder<T> {
  /// Creates a swell-from-inside transition route.
  ApplianceSwellRoute({
    required WidgetBuilder builder,
    required this.appliance,
    this.originRect,
    this.originColor = const Color(0xFFFAFBFD),
    this.originRadius = 16.0,
  }) : super(
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return _ApplianceSwellView(
              animation: animation,
              appliance: appliance,
              originRect: originRect,
              originColor: originColor,
              originRadius: originRadius,
              child: child,
            );
          },
        );

  /// Clean vector appliance glyph centered inside the swelling card.
  final ApplianceKind appliance;

  /// Screen-space rectangle of the tapped Home appliance tile.
  final Rect? originRect;

  /// Resting surface color of the tapped tile.
  final Color originColor;

  /// Resting corner radius of the tapped tile.
  final double originRadius;
}

class _ApplianceSwellView extends StatelessWidget {
  const _ApplianceSwellView({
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
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) {
      return child;
    }

    final t = context.tokens;
    final screenSize = MediaQuery.sizeOf(context);
    final screenRect = Offset.zero & screenSize;
    final startRect = originRect ??
        Rect.fromCenter(
          center: screenSize.center(Offset.zero),
          width: 156,
          height: 112,
        );

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, pageChild) {
        final v = animation.value;
        if (v >= 0.999) {
          return pageChild!;
        }

        final swellProgress = Curves.easeOutExpo.transform(
          (v / 0.62).clamp(0.0, 1.0),
        );
        final currentRect = Rect.lerp(startRect, screenRect, swellProgress)!;
        final currentRadius = lerpDouble(originRadius, 0.0, swellProgress)!;
        final colorBlend = (v / 0.60).clamp(0.0, 1.0);
        final currentColor = Color.lerp(
          Color.lerp(originColor, t.accentWash, (colorBlend * 1.4).clamp(0.0, 1.0)),
          t.canvas,
          ((v - 0.35) / 0.30).clamp(0.0, 1.0),
        )!;

        // Clean glyph fades out right as the card reaches full width.
        final glyphOpacity = (1.0 - ((v - 0.36) / 0.22)).clamp(0.0, 1.0);
        final glyphScale = lerpDouble(1.0, 1.24, swellProgress)!;

        // Destination page is rendered strictly at full width after 0.55.
        final contentProgress = ((v - 0.55) / 0.45).clamp(0.0, 1.0);
        final contentOpacity = Curves.easeOutCubic.transform(contentProgress);
        final contentSlideY = lerpDouble(0.025, 0.0, contentOpacity)!;

        final backdropOpacity = (swellProgress * 0.24).clamp(0.0, 0.24);

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            IgnorePointer(
              child: ColoredBox(
                color: t.inkPrimary.withValues(alpha: backdropOpacity),
              ),
            ),
            // Clean swelling card: glyph only, NEVER clipped destination text.
            Positioned.fromRect(
              rect: currentRect,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: currentColor,
                  borderRadius: BorderRadius.circular(currentRadius),
                  border: swellProgress < 0.96
                      ? Border.all(
                          color: t.accentBorder.withValues(
                            alpha: (1.0 - swellProgress).clamp(0.0, 1.0),
                          ),
                          width: 1.0,
                        )
                      : null,
                  boxShadow: swellProgress < 0.96
                      ? <BoxShadow>[
                          BoxShadow(
                            color: t.inkPrimary.withValues(
                              alpha: 0.10 * (1.0 - swellProgress),
                            ),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ]
                      : null,
                ),
                child: glyphOpacity > 0.0
                    ? Center(
                        child: Opacity(
                          opacity: glyphOpacity,
                          child: Transform.scale(
                            scale: glyphScale,
                            child: ApplianceGlyph(
                              kind: appliance,
                              size: 46,
                              color: t.inkPrimary,
                              accentColor: t.accent,
                              strokeWidth: 2.2,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            // Full-width destination page fades/settles in once card is open.
            if (contentOpacity > 0.0)
              FractionalTranslation(
                translation: Offset(0.0, contentSlideY),
                child: Opacity(
                  opacity: contentOpacity,
                  child: pageChild,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Interactive Home appliance tile that captures its exact screen [Rect] and
/// launches [destinationBuilder] via [ApplianceSwellRoute].
class ApplianceSwellTile extends StatefulWidget {
  /// Creates a swell-from-inside appliance launcher tile.
  const ApplianceSwellTile({
    super.key,
    required this.appliance,
    required this.destinationBuilder,
    required this.child,
    this.originColor,
    this.originRadius = 16.0,
  });

  /// Appliance silhouette centered inside the swelling card.
  final ApplianceKind appliance;

  /// Builds the destination category screen.
  final WidgetBuilder destinationBuilder;

  /// Card interior content rendered at rest.
  final Widget child;

  /// Optional resting card fill override (defaults to `context.tokens.surface`).
  final Color? originColor;

  /// Resting card corner radius (`16.0` default).
  final double originRadius;

  @override
  State<ApplianceSwellTile> createState() => _ApplianceSwellTileState();
}

class _ApplianceSwellTileState extends State<ApplianceSwellTile> {
  final GlobalKey _anchorKey = GlobalKey();

  Rect? _captureOriginRect() {
    final renderObject = _anchorKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.attached) return null;
    if (!renderObject.hasSize || renderObject.size.isEmpty) return null;
    final offset = renderObject.localToGlobal(Offset.zero);
    return offset & renderObject.size;
  }

  void _launch() {
    final t = context.tokens;
    Navigator.of(context).push(
      ApplianceSwellRoute<void>(
        appliance: widget.appliance,
        originRect: _captureOriginRect(),
        originColor: widget.originColor ?? t.surface,
        originRadius: widget.originRadius,
        builder: widget.destinationBuilder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(widget.originRadius);
    final face = widget.originColor ?? t.surface;

    return KeyedSubtree(
      key: _anchorKey,
      child: KineticPressShell(
        onTap: _launch,
        faceColor: face,
        pressedFaceColor: t.accentWash,
        lipColor: const Color(0xFFD4DEE9),
        borderRadius: radius,
        border: BorderSide(color: t.hairline, width: 1.0),
        lipHeight: 2.5,
        fullWidth: true,
        splashColor: t.accent.withValues(alpha: 0.10),
        highlightColor: t.accent.withValues(alpha: 0.04),
        child: widget.child,
      ),
    );
  }
}

/// Crisp native horizontal slide-in push route (`340ms`, `Curves.easeOutQuart`)
/// with subtle `-0.18` parallax drift on the outgoing screen and a soft edge
/// shadow. Used for Category -> Diagnostic Tree, Guide Detail, Search, Codes,
/// Log, and Photo Triage match navigation.
class SlideLeftRoute<T> extends PageRouteBuilder<T> {
  /// Creates a horizontal slide-left push route.
  SlideLeftRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 340),
          reverseTransitionDuration: const Duration(milliseconds: 260),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (MediaQuery.of(context).disableAnimations) {
              return child;
            }

            final inCurve = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutQuart,
              reverseCurve: Curves.easeInCubic,
            );
            final outCurve = CurvedAnimation(
              parent: secondaryAnimation,
              curve: Curves.easeOutQuart,
              reverseCurve: Curves.easeInCubic,
            );

            final incomingSlide = Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(inCurve);

            final outgoingParallax = Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.18, 0.0),
            ).animate(outCurve);

            return AnimatedBuilder(
              animation: Listenable.merge(<Listenable>[animation, secondaryAnimation]),
              child: child,
              builder: (context, pageChild) {
                final showEdgeShadow =
                    animation.value > 0.0 && animation.value < 0.999;
                final dimAlpha = (outCurve.value * 0.06).clamp(0.0, 0.06);

                return SlideTransition(
                  position: outgoingParallax,
                  child: SlideTransition(
                    position: incomingSlide,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        boxShadow: showEdgeShadow
                            ? const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0x181E2631),
                                  blurRadius: 18,
                                  offset: Offset(-4, 0),
                                ),
                              ]
                            : null,
                      ),
                      child: dimAlpha > 0.0
                          ? Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                pageChild!,
                                IgnorePointer(
                                  child: ColoredBox(
                                    color: const Color(0xFF1E2631)
                                        .withValues(alpha: dimAlpha),
                                  ),
                                ),
                              ],
                            )
                          : pageChild,
                    ),
                  ),
                );
              },
            );
          },
        );
}

/// Smooth bottom-up spring rise transition (`340ms`, `Curves.easeOutCubic`)
/// with a soft dimmed backdrop. Used for Photo Triage screen entry.
class BottomSheetSpringRoute<T> extends PageRouteBuilder<T> {
  /// Creates a bottom-up spring rise route.
  BottomSheetSpringRoute({required WidgetBuilder builder})
      : super(
          opaque: false,
          barrierColor: Colors.transparent,
          transitionDuration: const Duration(milliseconds: 340),
          reverseTransitionDuration: const Duration(milliseconds: 260),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (MediaQuery.of(context).disableAnimations) {
              return child;
            }
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                AnimatedBuilder(
                  animation: curved,
                  builder: (context, _) {
                    return IgnorePointer(
                      child: ColoredBox(
                        color: const Color(0xFF1E2631)
                            .withValues(alpha: 0.36 * curved.value),
                      ),
                    );
                  },
                ),
                SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.0, 1.0),
                    end: Offset.zero,
                  ).animate(curved),
                  child: child,
                ),
              ],
            );
          },
        );
}

/// Shows a calm modal bottom sheet with a smooth `340ms` `Curves.easeOutCubic`
/// bottom-up rise and soft dimmed backdrop.
Future<T?> showRepairItBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
}) {
  unawaited(HapticFeedback.selectionClick());
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    barrierColor: context.tokens.inkPrimary.withValues(alpha: 0.40),
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 340),
      reverseDuration: Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
    builder: builder,
  );
}
