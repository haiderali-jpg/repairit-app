import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'tactile_pressable.dart';

/// Recessed Instrument Timer Well rendered inline inside a repair step.
///
/// Features large tabular countdown figures, a finite `3px` progress rail,
/// optically offset (`+1.5px` right) circular play glyph, and tactile controls
/// with `HapticFeedback.lightImpact()` on interactions and
/// `HapticFeedback.mediumImpact()` upon reaching `00:00`.
class CountdownTimerBox extends StatefulWidget {
  /// Creates a wait timer counting down from [totalSeconds].
  const CountdownTimerBox({
    super.key,
    required this.totalSeconds,
    this.label = 'Wait timer',
  });

  /// Starting countdown duration in seconds.
  final int totalSeconds;

  /// Short descriptive label above the readout.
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
    HapticFeedback.lightImpact();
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
        HapticFeedback.mediumImpact();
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
    HapticFeedback.lightImpact();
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

  double get _elapsedFraction {
    if (widget.totalSeconds <= 0) return 1.0;
    final elapsed = widget.totalSeconds - _remainingSeconds;
    return (elapsed / widget.totalSeconds).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final radius = BorderRadius.circular(t.radiusControl);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: _isComplete ? t.accentWash : t.surfaceRecessed,
          borderRadius: radius,
          border: Border.all(
            color: _isComplete || _isRunning ? t.accentBorder : t.hairline,
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  _isComplete ? AppIcons.check : AppIcons.timer,
                  size: AppIcons.sizeCompact,
                  color: _isComplete || _isRunning ? t.accent : t.inkMuted,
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
                          _isComplete || _isRunning ? t.accent : t.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _formatMmSs(_remainingSeconds),
              style: text.metricDisplay.copyWith(
                color: _isComplete ? t.accent : t.inkPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 3,
                width: double.infinity,
                color: t.hairline,
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: _isComplete ? 1.0 : _elapsedFraction,
                  child: Container(
                    height: 3,
                    color: t.accent,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                TactilePressable(
                  onTap: _toggleStartPause,
                  borderRadius: radius,
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.minTapTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: _isRunning ? t.surface : t.accent,
                      borderRadius: radius,
                      border: Border.all(
                        color: _isRunning ? t.borderInteractive : t.accent,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isRunning
                                ? t.surfaceRecessed
                                : t.onAccent.withValues(alpha: 0.16),
                          ),
                          child: Center(
                            child: Transform.translate(
                              offset: _isRunning
                                  ? Offset.zero
                                  : const Offset(1.5, 0),
                              child: Icon(
                                _isRunning ? AppIcons.pause : AppIcons.play,
                                size: 13,
                                color: _isRunning ? t.inkPrimary : t.onAccent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          _isRunning ? 'Pause' : 'Start',
                          style: text.bodyCompactBold.copyWith(
                            color: _isRunning ? t.inkPrimary : t.onAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                TactilePressable(
                  onTap: _reset,
                  borderRadius: radius,
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.minTapTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: t.surface,
                      borderRadius: radius,
                      border: Border.all(color: t.borderInteractive, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          AppIcons.refresh,
                          size: 16,
                          color: t.inkSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Reset',
                          style: text.bodyCompactBold.copyWith(
                            color: t.inkPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
