import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';

/// Principle 1 — **Pulse to Confirm Success**.
///
/// Runs a strictly finite `320ms` scale pop (`1.0 -> 1.14 -> 1.0`,
/// `Curves.easeOutBack` up, `Curves.easeOutCubic` settle) paired with an
/// expanding soft brand-tinted halo ring (`opacity 0.35 -> 0.0`) whenever
/// [trigger] increments. Zero repeating controllers and zero `Timer`s.
class SuccessPulse extends StatefulWidget {
  /// Creates a finite success pulse wrapper.
  const SuccessPulse({
    super.key,
    required this.trigger,
    required this.child,
    this.haloColor,
    this.haloPadding = 10.0,
    this.onComplete,
  });

  /// Monotonically incremented counter that fires the pulse when changed.
  final int trigger;

  /// Content scaled and ringed during the pulse.
  final Widget child;

  /// Optional ring color (defaults to `context.tokens.accent`).
  final Color? haloColor;

  /// Extra outward expansion radius for the halo ring in logical pixels.
  final double haloPadding;

  /// Optional callback invoked once the finite `320ms` pulse completes.
  final VoidCallback? onComplete;

  @override
  State<SuccessPulse> createState() => _SuccessPulseState();
}

class _SuccessPulseState extends State<SuccessPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onComplete?.call();
      }
    });
  }

  @override
  void didUpdateWidget(covariant SuccessPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger && widget.trigger > 0) {
      if (MediaQuery.of(context).disableAnimations) {
        widget.onComplete?.call();
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ringColor = widget.haloColor ?? context.tokens.accent;

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        final isActive = _controller.isAnimating || (t > 0.0 && t < 1.0);
        final double scale;
        final double ringProgress;
        final double ringOpacity;

        if (!isActive) {
          scale = 1.0;
          ringProgress = 0.0;
          ringOpacity = 0.0;
        } else {
          if (t < 0.42) {
            final up = Curves.easeOutBack.transform((t / 0.42).clamp(0.0, 1.0));
            scale = 1.0 + 0.14 * up;
          } else {
            final down = Curves.easeOutCubic
                .transform(((t - 0.42) / 0.58).clamp(0.0, 1.0));
            scale = 1.14 - 0.14 * down;
          }
          ringProgress = Curves.easeOutCubic.transform(t);
          ringOpacity = (0.35 * (1.0 - t)).clamp(0.0, 0.35);
        }

        return CustomPaint(
          painter: isActive
              ? _SuccessHaloPainter(
                  progress: ringProgress,
                  color: ringColor.withValues(alpha: ringOpacity),
                  expansion: widget.haloPadding,
                )
              : null,
          child: Transform.scale(
            scale: scale,
            child: child,
          ),
        );
      },
    );
  }
}

class _SuccessHaloPainter extends CustomPainter {
  const _SuccessHaloPainter({
    required this.progress,
    required this.color,
    required this.expansion,
  });

  final double progress;
  final Color color;
  final double expansion;

  @override
  void paint(Canvas canvas, Size size) {
    if (color.a <= 0.001) return;
    final center = size.center(Offset.zero);
    final baseRadius = math.max(size.width, size.height) * 0.42;
    final radius = baseRadius + expansion * progress;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * (1.0 - progress * 0.5)
      ..isAntiAlias = true;
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _SuccessHaloPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.expansion != expansion;
  }
}

/// Principle 3 — **Crossfade Icon With Blur**.
///
/// Swaps [icon] over `220ms` with a brief Gaussian blur peak (`sigma: 3.5`)
/// right at the midpoint (`t = 0.5`), disabled cleanly at rest so rendering
/// remains razor sharp and test-friendly.
class BlurCrossfadeIcon extends StatelessWidget {
  /// Creates a blur-crossfade icon swapper.
  const BlurCrossfadeIcon({
    super.key,
    required this.icon,
    this.iconKey,
    this.size = 20.0,
    this.color,
    this.duration = const Duration(milliseconds: 220),
  });

  /// Icon glyph to render.
  final IconData icon;

  /// Optional explicit key distinguishing icon states.
  final Object? iconKey;

  /// Logical icon size.
  final double size;

  /// Optional icon tint color.
  final Color? color;

  /// Swap animation duration (`220ms` default).
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return BlurCrossfadeContent(
      duration: duration,
      child: Icon(
        icon,
        key: ValueKey<Object>(iconKey ?? icon.codePoint),
        size: size,
        color: color,
      ),
    );
  }
}

/// Generic blur-crossfade switcher used by [BlurCrossfadeIcon] and step badges.
class BlurCrossfadeContent extends StatelessWidget {
  /// Creates a blur-crossfade content switcher.
  const BlurCrossfadeContent({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 220),
    this.maxSigma = 3.5,
  });

  /// Keyed child widget to crossfade cleanly.
  final Widget child;

  /// Swap duration (`220ms` default).
  final Duration duration;

  /// Peak Gaussian blur radius at the midpoint of the crossfade.
  final double maxSigma;

  @override
  Widget build(BuildContext context) {
    final effectiveDuration = AppTheme.motionDuration(context, duration);

    return AnimatedSwitcher(
      duration: effectiveDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (switchedChild, animation) {
        return AnimatedBuilder(
          animation: animation,
          child: switchedChild,
          builder: (context, child) {
            final t = animation.value;
            final sigma = (1.0 - (2.0 * t - 1.0).abs()) * maxSigma;
            final opacity = t.clamp(0.0, 1.0);
            final scale = 0.88 + 0.12 * t;
            final content = Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: scale,
                child: child,
              ),
            );
            if (sigma <= 0.05) {
              return content;
            }
            return ImageFiltered(
              enabled: true,
              imageFilter: ui.ImageFilter.blur(
                sigmaX: sigma,
                sigmaY: sigma,
              ),
              child: content,
            );
          },
        );
      },
      child: child,
    );
  }
}

/// Principle 5 — **Use Mask to Reveal**.
///
/// Finite `260ms` vertical clip/wipe reveal (`Curves.easeOutQuart`) used for
/// Diagnosis Result sections, safety banners, and inline validation feedback.
class MaskReveal extends StatefulWidget {
  /// Creates a vertical mask reveal widget.
  const MaskReveal({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 260),
    this.alignment = Alignment.topCenter,
  });

  /// Content revealed via clip wipe.
  final Widget child;

  /// Reveal duration (`260ms` default).
  final Duration duration;

  /// Anchor alignment for the vertical clip wipe.
  final Alignment alignment;

  @override
  State<MaskReveal> createState() => _MaskRevealState();
}

class _MaskRevealState extends State<MaskReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 0.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1.0;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final v = Curves.easeOutQuart.transform(_controller.value).clamp(0.0, 1.0);
        return ClipRect(
          clipper: _VerticalMaskClipper(
            factor: v,
            alignment: widget.alignment,
          ),
          child: Opacity(
            opacity: v >= 0.999 ? 1.0 : (0.2 + 0.8 * v).clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
    );
  }
}

class _VerticalMaskClipper extends CustomClipper<Rect> {
  const _VerticalMaskClipper({
    required this.factor,
    required this.alignment,
  });

  final double factor;
  final Alignment alignment;

  @override
  Rect getClip(Size size) {
    final clamped = factor.clamp(0.0, 1.0);
    if (clamped >= 0.999) {
      return Offset.zero & size;
    }
    final h = size.height * clamped;
    final top = (size.height - h) * ((alignment.y + 1.0) / 2.0);
    return Rect.fromLTWH(0.0, top, size.width, h);
  }

  @override
  bool shouldReclip(covariant _VerticalMaskClipper oldClipper) {
    return oldClipper.factor != factor || oldClipper.alignment != alignment;
  }
}

/// Principle 6 — **Stage the Focus**.
///
/// Gently recesses the background layer (`scale: 0.97`, `240ms`) with a subtle
/// dim overlay whenever a Focus Card or modal bottom sheet takes center stage.
class StageFocusContainer extends StatelessWidget {
  /// Creates a focus-staging wrapper.
  const StageFocusContainer({
    super.key,
    required this.recessed,
    required this.child,
    this.duration = const Duration(milliseconds: 240),
  });

  /// True while a foreground modal sheet or focus card is active.
  final bool recessed;

  /// Background screen content.
  final Widget child;

  /// Transition duration (`240ms` default).
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final effectiveDuration = AppTheme.motionDuration(context, duration);
    final dimColor = context.tokens.inkPrimary;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        AnimatedScale(
          scale: recessed ? 0.97 : 1.0,
          duration: effectiveDuration,
          curve: Curves.easeOutCubic,
          child: child,
        ),
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: recessed ? 0.08 : 0.0,
            duration: effectiveDuration,
            curve: Curves.easeOutCubic,
            child: ColoredBox(color: dimColor),
          ),
        ),
      ],
    );
  }
}

/// Principle 8 — **Show Progress**.
///
/// Strictly finite animated horizontal progress bar (`280ms`,
/// `Curves.easeOutCubic`) that settles cleanly under `pumpAndSettle()`.
class InlineProgressBar extends StatelessWidget {
  /// Creates a calm finite progress bar.
  const InlineProgressBar({
    super.key,
    required this.progress,
    this.color,
    this.trackColor,
    this.height = 4.0,
    this.duration = const Duration(milliseconds: 280),
  });

  /// Progress fraction clamped to `[0.0, 1.0]`.
  final double progress;

  /// Optional active bar color (defaults to `context.tokens.accent`).
  final Color? color;

  /// Optional track fill color (defaults to `context.tokens.surfaceRecessed`).
  final Color? trackColor;

  /// Logical bar height (`4.0dp` default).
  final double height;

  /// Width transition duration (`280ms` default).
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final effectiveDuration = AppTheme.motionDuration(context, duration);

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: ColoredBox(
          color: trackColor ?? t.surfaceRecessed,
          child: AnimatedFractionallySizedBox(
            duration: effectiveDuration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.centerLeft,
            widthFactor: progress.clamp(0.0, 1.0),
            child: ColoredBox(
              color: color ?? t.accent,
            ),
          ),
        ),
      ),
    );
  }
}

/// Principle 9 — **Stagger List Rows 50ms Apart**.
///
/// Zero-`Timer` single finite controller entrance for the first 6–8 visible
/// rows (`index.clamp(0, 7) * 50ms` delay + `220ms` item settle = `<= 570ms`).
class StaggeredListItem extends StatefulWidget {
  /// Creates a staggered list entrance item.
  const StaggeredListItem({
    super.key,
    required this.index,
    required this.child,
    this.stepDelay = const Duration(milliseconds: 50),
    this.itemDuration = const Duration(milliseconds: 220),
    this.maxStaggerIndex = 7,
    this.slideOffsetY = 12.0,
  });

  /// Zero-based position in the list or grid.
  final int index;

  /// Row or tile widget.
  final Widget child;

  /// Stagger spacing between consecutive rows (`50ms` default).
  final Duration stepDelay;

  /// Individual row entrance duration (`220ms` default).
  final Duration itemDuration;

  /// Maximum index delayed so deep rows settle promptly.
  final int maxStaggerIndex;

  /// Subtle upward translation in logical pixels (`12px` default).
  final double slideOffsetY;

  @override
  State<StaggeredListItem> createState() => _StaggeredListItemState();
}

class _StaggeredListItemState extends State<StaggeredListItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    final clampedIndex = widget.index.clamp(0, widget.maxStaggerIndex);
    final delayMs = clampedIndex * widget.stepDelay.inMilliseconds;
    final itemMs = widget.itemDuration.inMilliseconds;
    final totalMs = delayMs + itemMs;

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: math.max(1, totalMs)),
    );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        totalMs > 0 ? delayMs / totalMs : 0.0,
        1.0,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1.0;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) {
        final v = _progress.value;
        final isDone = v >= 0.999;
        return Opacity(
          opacity: isDone ? 1.0 : v.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: isDone ? Offset.zero : Offset(0, widget.slideOffsetY * (1.0 - v)),
            child: child,
          ),
        );
      },
    );
  }
}

/// Principles 2 & 10 — **Expand Element** & **Snappy Drop-Downs (150–250ms)**.
///
/// Unclipped tonal vertical expansion (`200ms`, `Curves.easeOutCubic`) with
/// synchronized opacity so multi-line text never gets sliced mid-transition.
class SnappyDisclosure extends StatelessWidget {
  /// Creates a snappy unclipped disclosure container.
  const SnappyDisclosure({
    super.key,
    required this.expanded,
    required this.child,
    this.duration = const Duration(milliseconds: 200),
    this.alignment = Alignment.topCenter,
  });

  /// Whether [child] is currently expanded.
  final bool expanded;

  /// Full-width content revealed inside the panel.
  final Widget child;

  /// Transition duration (`200ms` default).
  final Duration duration;

  /// Vertical anchor alignment during expansion.
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final effectiveDuration = AppTheme.motionDuration(context, duration);

    return AnimatedSize(
      duration: effectiveDuration,
      curve: Curves.easeOutCubic,
      alignment: alignment,
      child: AnimatedOpacity(
        opacity: expanded ? 1.0 : 0.0,
        duration: effectiveDuration,
        curve: Curves.easeOutCubic,
        child: expanded ? child : const SizedBox.shrink(),
      ),
    );
  }
}

/// Principle 11 — **Squash and Stretch Knob**.
///
/// Custom tactile Material 3 pill toggle (`52x32` track inside a `48dp` target):
/// when toggled, the thumb briefly elongates horizontally (`width * 1.28`,
/// `height * 0.90`) mid-slide (`220ms`) and settles with a soft squash bounce
/// (`Curves.easeOutBack`) plus `HapticFeedback.selectionClick()`.
class SquashSwitch extends StatefulWidget {
  /// Creates a tactile squash-and-stretch Material 3 switch.
  const SquashSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  /// Current toggle state.
  final bool value;

  /// Called with the toggled value on tap. When null, renders disabled.
  final ValueChanged<bool>? onChanged;

  /// Accessible label exposed to screen readers.
  final String? semanticLabel;

  @override
  State<SquashSwitch> createState() => _SquashSwitchState();
}

class _SquashSwitchState extends State<SquashSwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: widget.value ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant SquashSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      if (MediaQuery.of(context).disableAnimations) {
        _controller.value = widget.value ? 1.0 : 0.0;
      } else if (widget.value) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    final callback = widget.onChanged;
    if (callback == null) return;
    unawaited(HapticFeedback.selectionClick());
    callback(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = widget.onChanged != null;

    return Semantics(
      toggled: widget.value,
      enabled: enabled,
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? _handleTap : null,
        child: SizedBox(
          width: 56,
          height: AppSpacing.minTapTarget,
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final raw = _controller.value;
                final slideT = Curves.easeOutBack.transform(raw);
                final clampedSlide = raw.clamp(0.0, 1.0);
                // Smooth mid-slide squash-and-stretch factor peaking at raw = 0.5.
                final stretch = math.sin(clampedSlide * math.pi);

                const trackW = 52.0;
                const trackH = 32.0;
                const pad = 4.0;
                final baseKnob = 16.0 + 8.0 * clampedSlide;
                final knobW = baseKnob * (1.0 + 0.28 * stretch);
                final knobH = baseKnob * (1.0 - 0.10 * stretch);

                final maxTravel = trackW - pad * 2.0 - knobW;
                final knobLeft = (pad + maxTravel * slideT)
                    .clamp(2.0, trackW - knobW - 2.0);
                final knobTop = (trackH - knobH) / 2.0;

                final trackColor = Color.lerp(
                  t.surfaceRecessed,
                  enabled ? t.accent : t.surfacePressed,
                  clampedSlide,
                )!;
                final borderColor = Color.lerp(
                  t.borderInteractive,
                  enabled ? t.accent : t.hairline,
                  clampedSlide,
                )!;
                final thumbColor = Color.lerp(
                  enabled ? t.inkSecondary : t.inkMuted,
                  enabled ? t.onAccent : t.inkMuted,
                  clampedSlide,
                )!;

                return Container(
                  width: trackW,
                  height: trackH,
                  decoration: BoxDecoration(
                    color: trackColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderColor, width: 1.5),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      Positioned(
                        left: knobLeft,
                        top: knobTop,
                        child: Container(
                          width: knobW,
                          height: knobH,
                          decoration: BoxDecoration(
                            color: thumbColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Principle 12 — **Follow-Through (Details Settle After Container)**.
///
/// Zero-`Timer` single finite controller delaying inner detail blocks `50–80ms`
/// behind their outer card/sheet container with a gentle `10px` vertical settle.
class FollowThroughBlock extends StatefulWidget {
  /// Creates a follow-through settling block.
  const FollowThroughBlock({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 60),
    this.duration = const Duration(milliseconds: 220),
    this.offsetY = 10.0,
  });

  /// Inner detail block (title, body instructions, or CTA).
  final Widget child;

  /// Delay after container start before this block settles.
  final Duration delay;

  /// Settle animation duration (`220ms` default).
  final Duration duration;

  /// Initial downward offset in logical pixels (`10px` default).
  final double offsetY;

  @override
  State<FollowThroughBlock> createState() => _FollowThroughBlockState();
}

class _FollowThroughBlockState extends State<FollowThroughBlock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    final delayMs = widget.delay.inMilliseconds;
    final durMs = widget.duration.inMilliseconds;
    final totalMs = math.max(1, delayMs + durMs);

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        delayMs / totalMs,
        1.0,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1.0;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) {
        final v = _progress.value;
        final isDone = v >= 0.999;
        return Opacity(
          opacity: isDone ? 1.0 : v.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: isDone ? Offset.zero : Offset(0, widget.offsetY * (1.0 - v)),
            child: child,
          ),
        );
      },
    );
  }
}

/// Finite horizontal damped-shake feedback for invalid form submissions.
///
/// Triggers whenever [trigger] increments. Keeps a stable widget tree shape
/// (`Transform.translate` always present) so child `TextField` state is never
/// reset, and settles cleanly in `360ms` with zero `Timer`s.
class ShakeFeedback extends StatefulWidget {
  /// Creates a subtle horizontal shake wrapper.
  const ShakeFeedback({
    super.key,
    required this.trigger,
    required this.child,
    this.distance = 8.0,
    this.duration = const Duration(milliseconds: 360),
  });

  /// Monotonically incremented counter that triggers a shake when changed.
  final int trigger;

  /// Form card or field group to shake horizontally.
  final Widget child;

  /// Peak horizontal offset in logical pixels (`8.0dp` default).
  final double distance;

  /// Finite shake duration (`360ms` default).
  final Duration duration;

  @override
  State<ShakeFeedback> createState() => _ShakeFeedbackState();
}

class _ShakeFeedbackState extends State<ShakeFeedback>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
  }

  @override
  void didUpdateWidget(covariant ShakeFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger && widget.trigger > 0) {
      if (MediaQuery.of(context).disableAnimations) {
        _controller.value = 0.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        final isActive = _controller.isAnimating || (t > 0.0 && t < 1.0);
        final dx = isActive
            ? math.sin(t * math.pi * 5.0) * (1.0 - t) * widget.distance
            : 0.0;
        return Transform.translate(
          offset: Offset(dx, 0.0),
          child: child,
        );
      },
    );
  }
}
