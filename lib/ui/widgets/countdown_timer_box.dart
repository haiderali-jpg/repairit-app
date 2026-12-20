import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'kinetic_button.dart';

/// Bold Carbon Black (`#111114`) Instrument Timer Dial with an Electric Orange
/// (`#FF5500`) circular countdown ring driven purely by remaining seconds
/// (zero infinite animation tickers so `tester.pumpAndSettle()` terminates).
class CountdownTimerBox extends StatefulWidget {
  /// Creates a wait timer counting down from [totalSeconds].
  const CountdownTimerBox({
    super.key,
    required this.totalSeconds,
    this.label = 'Wait timer',
  });

  /// Starting countdown duration in seconds.
  final int totalSeconds;

  /// Short descriptive label above the dial.
  final String label;

  @override
  State<CountdownTimerBox> createState() => _CountdownTimerBoxState();
}

class _CountdownTimerBoxState extends State<CountdownTimerBox> {
  Timer? _timer;
  late int _remainingSeconds;
  bool _isRunning = false;
  bool _isComplete = false;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.totalSeconds > 0 ? widget.totalSeconds : 0;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  void _toggleStartPause() {
    if (_isRunning) {
      _pause();
    } else {
      _start();
    }
  }

  void _start() {
    if (_remainingSeconds <= 0) {
      setState(() {
        _remainingSeconds = widget.totalSeconds;
        _isComplete = false;
      });
    }
    _timer?.cancel();
    setState(() {
      _isRunning = true;
      _isComplete = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _timer = null;
        unawaited(HapticFeedback.mediumImpact());
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
          _isComplete = true;
        });
      } else {
        setState(() {
          _remainingSeconds--;
        });
      }
    });
  }

  void _pause() {
    _timer?.cancel();
    _timer = null;
    setState(() {
      _isRunning = false;
    });
  }

  void _reset() {
    _timer?.cancel();
    _timer = null;
    setState(() {
      _remainingSeconds = widget.totalSeconds > 0 ? widget.totalSeconds : 0;
      _isRunning = false;
      _isComplete = false;
    });
  }

  String _formatMmSs(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  double get _remainingFraction {
    if (widget.totalSeconds <= 0) return 0.0;
    return (_remainingSeconds / widget.totalSeconds).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final ringColor = _isComplete ? t.safe : t.accent;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: t.instrumentSurface,
          borderRadius: BorderRadius.circular(t.radiusCard),
          border: Border.all(color: t.instrumentBorder, width: 1.5),
          boxShadow: t.ambientShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  _isComplete ? AppIcons.check : AppIcons.timer,
                  size: 16,
                  color: ringColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    (_isComplete ? 'Wait complete' : widget.label)
                        .toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.eyebrow.copyWith(
                      color:
                          _isComplete ? t.safeWash : t.instrumentInkMuted,
                    ),
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isRunning
                        ? t.accent
                        : _isComplete
                            ? t.safe
                            : t.instrumentBorder,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: 152,
              height: 152,
              child: CustomPaint(
                painter: _TimerRingPainter(
                  progress: _isComplete ? 1.0 : _remainingFraction,
                  trackColor: t.instrumentBorder,
                  progressColor: ringColor,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        _formatMmSs(_remainingSeconds),
                        style: text.metricDisplay.copyWith(
                          color: _isComplete
                              ? t.safeWash
                              : t.instrumentInkPrimary,
                          fontSize: 30,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _isComplete
                            ? 'DONE'
                            : _isRunning
                                ? 'RUNNING'
                                : 'READY',
                        style: text.eyebrow.copyWith(
                          fontSize: 10,
                          color: _isRunning
                              ? t.accent
                              : t.instrumentInkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              alignment: WrapAlignment.center,
              children: <Widget>[
                KineticButton(
                  label: _isRunning ? 'Pause' : 'Start',
                  icon: _isRunning ? AppIcons.pause : AppIcons.play,
                  iconOffset:
                      _isRunning ? Offset.zero : const Offset(1.5, 0),
                  variant: _isRunning
                      ? KineticButtonVariant.carbon
                      : KineticButtonVariant.orange,
                  fullWidth: false,
                  compact: true,
                  onPressed: _toggleStartPause,
                ),
                KineticButton(
                  label: 'Reset',
                  icon: AppIcons.refresh,
                  variant: KineticButtonVariant.surface,
                  fullWidth: false,
                  compact: true,
                  onPressed: _reset,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  const _TimerRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - 14) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    // Subtle 12-tick instrument dial bezel
    final tickPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final angle = -math.pi / 2 + (i * math.pi * 2 / 12);
      final outer = Offset(
        center.dx + math.cos(angle) * (radius - 9),
        center.dy + math.sin(angle) * (radius - 9),
      );
      final inner = Offset(
        center.dx + math.cos(angle) * (radius - 13),
        center.dy + math.sin(angle) * (radius - 13),
      );
      canvas.drawLine(inner, outer, tickPaint);
    }

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final sweep = math.pi * 2 * progress.clamp(0.0, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TimerRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
