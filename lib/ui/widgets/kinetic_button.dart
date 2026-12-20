import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';

/// Visual polarity for [KineticButton].
enum KineticButtonVariant {
  orange,
  carbon,
  danger,
  surface,
}

/// Hardware-tactile button with a crisp `3px` darker bottom bevel that
/// physically depresses (`+2.5px`, `80ms`, `Curves.easeOutCubic`) on press.
///
/// Uses a clean `Material` + `InkWell` hit target so `tester.tap()` ALWAYS
/// invokes [onPressed] reliably without competing gesture detectors.
class KineticButton extends StatefulWidget {
  /// Creates a mechanical hardware button.
  const KineticButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = KineticButtonVariant.orange,
    this.fullWidth = true,
    this.compact = false,
    this.iconOffset = Offset.zero,
  });

  /// Button caption text (ellipsized safely for `1.15x` Ahem test scaling).
  final String label;

  /// Tap callback. When null, renders disabled with flat bevel.
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? icon;

  /// Surface/bevel color polarity.
  final KineticButtonVariant variant;

  /// Expands horizontally to fill parent width when true.
  final bool fullWidth;

  /// Uses slightly tighter horizontal padding inside tight control rows.
  final bool compact;

  /// Optional optical nudge for asymmetric icons (e.g., Play `+1.5px` right).
  final Offset iconOffset;

  @override
  State<KineticButton> createState() => _KineticButtonState();
}

class _KineticButtonState extends State<KineticButton> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (!mounted || _isPressed == value) return;
    setState(() => _isPressed = value);
  }

  void _handleTap() {
    final callback = widget.onPressed;
    if (callback == null) return;
    if (widget.variant == KineticButtonVariant.danger) {
      unawaited(HapticFeedback.heavyImpact());
    } else {
      unawaited(HapticFeedback.lightImpact());
    }
    callback();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final enabled = widget.onPressed != null;
    final radius = BorderRadius.circular(t.radiusButton);
    final duration = AppTheme.motionDuration(context, AppTheme.pressDuration);

    final Color faceColor;
    final Color edgeColor;
    final Color foreground;
    final BorderSide border;

    if (!enabled) {
      faceColor = t.surfaceRecessed;
      edgeColor = t.surfacePressed;
      foreground = t.inkMuted;
      border = BorderSide(color: t.hairline, width: 1.5);
    } else {
      switch (widget.variant) {
        case KineticButtonVariant.orange:
          faceColor = _isPressed ? t.accentPressed : t.accent;
          edgeColor = t.accentEdge;
          foreground = t.onAccent;
          border = BorderSide.none;
          break;
        case KineticButtonVariant.carbon:
          faceColor = _isPressed ? t.instrumentWell : t.inkPrimary;
          edgeColor = t.carbonEdge;
          foreground = t.instrumentInkPrimary;
          border = BorderSide(color: t.instrumentBorder, width: 1);
          break;
        case KineticButtonVariant.danger:
          faceColor = _isPressed ? const Color(0xFFB91C1C) : t.danger;
          edgeColor = const Color(0xFF991B1B);
          foreground = t.onAccent;
          border = BorderSide.none;
          break;
        case KineticButtonVariant.surface:
          faceColor = _isPressed ? t.surfaceRecessed : t.surface;
          edgeColor = t.surfacePressed;
          foreground = t.inkPrimary;
          border = BorderSide(color: t.borderInteractive, width: 1.5);
          break;
      }
    }

    final topInset = (enabled && _isPressed) ? 2.5 : 0.0;
    final bottomInset = (enabled && _isPressed) ? 0.5 : 3.0;
    final minHeight = widget.compact ? 44.0 : AppSpacing.buttonHeight;

    final content = Row(
      mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (widget.icon != null) ...<Widget>[
          Transform.translate(
            offset: widget.iconOffset,
            child: Icon(
              widget.icon,
              size: widget.compact ? 17 : 19,
              color: foreground,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.cardTitle.copyWith(
              fontSize: widget.compact ? 14 : 15.5,
              color: foreground,
            ),
          ),
        ),
      ],
    );

    final buttonShell = DecoratedBox(
      decoration: BoxDecoration(
        color: edgeColor,
        borderRadius: radius,
      ),
      child: AnimatedPadding(
        duration: duration,
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.only(top: topInset, bottom: bottomInset),
        child: Material(
          color: faceColor,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: border,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? _handleTap : null,
            onHighlightChanged: enabled ? _setPressed : null,
            splashColor: foreground.withValues(alpha: 0.14),
            highlightColor: foreground.withValues(alpha: 0.06),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: minHeight,
                minWidth: AppSpacing.minTapTarget,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.compact ? AppSpacing.md : AppSpacing.lg,
                  vertical: widget.compact ? 10 : AppSpacing.md,
                ),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );

    return widget.fullWidth
        ? SizedBox(width: double.infinity, child: buttonShell)
        : buttonShell;
  }
}
