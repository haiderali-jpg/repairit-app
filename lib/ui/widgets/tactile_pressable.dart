import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';

/// Optional haptic response triggered on press commit.
enum TactileHaptic {
  none,
  selection,
  light,
}

/// Tactile press wrapper applying a crisp `0.985` scale-down (`90ms`,
/// `Curves.easeOutCubic`) without competing against child gesture recognizers.
///
/// When [onTap] is provided, wraps the child in `Material(type: transparency)`
/// and `InkWell` so decorated cards never throw ink-splash/DecoratedBox
/// assertions. When [onTap] is null, uses a non-competing [Listener] so child
/// buttons retain full tap behavior.
class TactilePressable extends StatefulWidget {
  /// Creates a tactile pressable surface.
  const TactilePressable({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius,
    this.pressedScale = 0.985,
    this.haptic = TactileHaptic.none,
    this.splashColor,
    this.highlightColor,
  });

  /// Content rendered inside the pressable surface.
  final Widget child;

  /// Tap callback. If null, pointer press scaling runs via a passive [Listener].
  final VoidCallback? onTap;

  /// Corner radius for clean ink-splash clipping.
  final BorderRadius? borderRadius;

  /// Scale factor while pressed (defaults to `0.985`).
  final double pressedScale;

  /// Optional haptic triggered right before [onTap].
  final TactileHaptic haptic;

  /// Optional custom splash tint.
  final Color? splashColor;

  /// Optional custom highlight tint.
  final Color? highlightColor;

  @override
  State<TactilePressable> createState() => _TactilePressableState();
}

class _TactilePressableState extends State<TactilePressable> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (!mounted || _isPressed == value) return;
    setState(() => _isPressed = value);
  }

  void _handleTap() {
    switch (widget.haptic) {
      case TactileHaptic.selection:
        HapticFeedback.selectionClick();
        break;
      case TactileHaptic.light:
        HapticFeedback.lightImpact();
        break;
      case TactileHaptic.none:
        break;
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = widget.borderRadius ?? BorderRadius.circular(t.radiusControl);
    final duration = AppTheme.motionDuration(context, AppTheme.pressDuration);

    final Widget interactiveChild;
    if (widget.onTap != null) {
      interactiveChild = Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          splashColor: widget.splashColor ?? t.inkPrimary.withValues(alpha: 0.05),
          highlightColor:
              widget.highlightColor ?? t.inkPrimary.withValues(alpha: 0.04),
          onHighlightChanged: _setPressed,
          onTap: _handleTap,
          child: widget.child,
        ),
      );
    } else {
      interactiveChild = Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: widget.child,
      );
    }

    return AnimatedScale(
      scale: _isPressed ? widget.pressedScale : 1.0,
      duration: duration,
      curve: Curves.easeOutCubic,
      child: interactiveChild,
    );
  }
}
