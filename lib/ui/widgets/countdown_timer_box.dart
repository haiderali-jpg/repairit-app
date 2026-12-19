import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Pure-Dart countdown wait timer rendered inline inside a guide step.
///
/// Always cancels its [Timer] in [dispose] and triggers
/// [HapticFeedback.mediumImpact] when reaching `00:00`.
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

  @override
  Widget build(BuildContext context) {
    final text = context.appText;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              const Icon(
                AppIcons.clock,
                size: AppIcons.size,
                color: AppColors.inkMuted,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  _isComplete ? 'Wait complete' : widget.label,
                  style: text.labelBold.copyWith(
                    color: _isComplete
                        ? AppColors.positive
                        : AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _formatMmSs(_remainingSeconds),
            style: text.metricDisplay.copyWith(
              color: _isComplete ? AppColors.positive : AppColors.inkPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: _toggleStartPause,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTapTarget,
                    AppSpacing.minTapTarget,
                  ),
                ),
                icon: Icon(
                  _isRunning ? AppIcons.pause : AppIcons.play,
                  size: AppIcons.size,
                ),
                label: Text(_isRunning ? 'Pause' : 'Start'),
              ),
              OutlinedButton.icon(
                onPressed: _reset,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTapTarget,
                    AppSpacing.minTapTarget,
                  ),
                ),
                icon: const Icon(AppIcons.refresh, size: AppIcons.size),
                label: const Text('Reset'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
