import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared physical `4px` 3D press-down shell powered by a finite
/// [AnimationController] (`85ms` down / `160ms` spring-back).
///
/// Even ultra-fast taps complete the full `4px` depression and rebound cleanly
/// via the controller status listener—with ZERO `Timer`/`Future.delayed`
/// allocations and a passive [Listener] that never competes with `InkWell.onTap`
/// or `tester.tap()`.
class KineticPressShell extends StatefulWidget {
  /// Creates a physical 3D press-down shell.
  const KineticPressShell({
    super.key,
    required this.child,
    required this.faceColor,
    required this.pressedFaceColor,
    required this.lipColor,
    required this.borderRadius,
    this.onTap,
    this.border = BorderSide.none,
    this.lipHeight = 4.0,
    this.hapticDanger = false,
    this.splashColor,
    this.highlightColor,
    this.fullWidth = false,
  });

  /// Inner content rendered inside the movable top face.
  final Widget child;

  /// Tap callback wired directly to `InkWell.onTap`. Null renders disabled.
  final VoidCallback? onTap;

  /// Resting top-face fill color.
  final Color faceColor;

  /// Top-face fill color at full depression (`t == 1.0`).
  final Color pressedFaceColor;

  /// Solid darker 3D base lip visible underneath the top face.
  final Color lipColor;

  /// Corner radius applied to both the top face and bottom lip.
  final BorderRadius borderRadius;

  /// Optional border painted around the top face.
  final BorderSide border;

  /// Height of the physical bottom lip (`4.0px` default).
  final double lipHeight;

  /// Fires `HapticFeedback.heavyImpact()` instead of `mediumImpact()` on press.
  final bool hapticDanger;

  /// Optional custom ink splash tint.
  final Color? splashColor;

  /// Optional custom ink highlight tint.
  final Color? highlightColor;

  /// Expands horizontally to fill parent width when true.
  final bool fullWidth;

  @override
  State<KineticPressShell> createState() => _KineticPressShellState();
}

class _KineticPressShellState extends State<KineticPressShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _isPointerDown = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 85),
      reverseDuration: const Duration(milliseconds: 160),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_isPointerDown && mounted) {
        _controller.reverse();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent _) {
    if (widget.onTap == null) return;
    _isPointerDown = true;
    unawaited(
      widget.hapticDanger
          ? HapticFeedback.heavyImpact()
          : HapticFeedback.mediumImpact(),
    );
    if (mounted && !MediaQuery.of(context).disableAnimations) {
      _controller.forward();
    }
  }

  void _onPointerRelease() {
    _isPointerDown = false;
    if (!mounted || MediaQuery.of(context).disableAnimations) return;
    if (_controller.isCompleted) {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final lip = widget.lipHeight;

    final interactiveFace = Material(
      color: widget.faceColor,
      shape: RoundedRectangleBorder(
        borderRadius: widget.borderRadius,
        side: widget.border,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        splashColor: widget.splashColor,
        highlightColor: widget.highlightColor,
        child: widget.child,
      ),
    );

    final stack = AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final v = _controller.value;
        final double t;
        if (_controller.status == AnimationStatus.reverse) {
          t = 1.0 - Curves.easeOutBack.transform(1.0 - v);
        } else {
          t = Curves.easeOutCubic.transform(v);
        }

        final clampedT = t.clamp(0.0, 1.0);
        final translateY = enabled ? lip * t : 0.0;
        final scale = enabled ? 1.0 - (0.03 * t.clamp(-0.15, 1.0)) : 1.0;
        final currentFace = Color.lerp(
          widget.faceColor,
          widget.pressedFaceColor,
          clampedT,
        )!;

        final face = v == 0.0
            ? interactiveFace
            : Material(
                color: currentFace,
                shape: RoundedRectangleBorder(
                  borderRadius: widget.borderRadius,
                  side: widget.border,
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onTap,
                  splashColor: widget.splashColor,
                  highlightColor: widget.highlightColor,
                  child: child,
                ),
              );

        return Stack(
          clipBehavior: Clip.none,
          fit: widget.fullWidth ? StackFit.passthrough : StackFit.loose,
          children: <Widget>[
            Positioned.fill(
              top: lip,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.lipColor,
                  borderRadius: widget.borderRadius,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: lip),
              child: Transform.translate(
                offset: Offset(0, translateY),
                child: Transform.scale(
                  scale: scale,
                  child: face,
                ),
              ),
            ),
          ],
        );
      },
    );

    final wrapped = Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: enabled ? _onPointerDown : null,
      onPointerUp: enabled ? (_) => _onPointerRelease() : null,
      onPointerCancel: enabled ? (_) => _onPointerRelease() : null,
      child: stack,
    );

    return widget.fullWidth
        ? SizedBox(width: double.infinity, child: wrapped)
        : wrapped;
  }
}
