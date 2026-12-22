import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../engine/engine.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'countdown_timer_box.dart';
import 'kinetic_button.dart';
import 'ledger_card.dart';
import 'motion_primitives.dart';

/// Hands-Busy Focus Mode view for [GuideDetailScreen].
///
/// Renders large, distraction-free swipeable step cards with pinned safety
/// warning banner and a thumb-zone **`Mark Done → Next Step`** (or
/// **`Finish Repair`**) pill CTA.
class StepFocusView extends StatefulWidget {
  /// Creates a hands-busy focus card view.
  const StepFocusView({
    super.key,
    required this.steps,
    required this.initialIndex,
    required this.tickedSteps,
    required this.safetyWarning,
    required this.isDanger,
    required this.onMarkStepDone,
    required this.onExitFocus,
    required this.onFinish,
  });

  /// All repair steps in the active guide.
  final List<RepairStep> steps;

  /// Index of the step tapped from Overview Mode.
  final int initialIndex;

  /// Currently completed step numbers.
  final Set<int> tickedSteps;

  /// Optional pinned safety warning displayed directly above the step card.
  final String safetyWarning;

  /// True when the guide carries a `danger` safety level.
  final bool isDanger;

  /// Marks [stepNumber] as complete.
  final ValueChanged<int> onMarkStepDone;

  /// Returns to Overview Checklist Mode.
  final VoidCallback onExitFocus;

  /// Called when tapping `"Finish Repair"` on the final step.
  final VoidCallback onFinish;

  @override
  State<StepFocusView> createState() => _StepFocusViewState();
}

class _StepFocusViewState extends State<StepFocusView> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.steps.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.steps.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _advanceOrFinish() {
    if (widget.steps.isEmpty) return;
    final currentStep = widget.steps[_currentIndex];
    unawaited(HapticFeedback.mediumImpact());
    widget.onMarkStepDone(currentStep.stepNumber);

    final isLast = _currentIndex >= widget.steps.length - 1;
    if (isLast) {
      widget.onFinish();
    } else {
      final duration = AppTheme.motionDuration(
        context,
        const Duration(milliseconds: 300),
      );
      if (duration == Duration.zero) {
        _pageController.jumpToPage(_currentIndex + 1);
      } else {
        unawaited(
          _pageController.nextPage(
            duration: duration,
            curve: Curves.easeOutCubic,
          ),
        );
      }
    }
  }

  void _goPrevious() {
    if (_currentIndex <= 0) return;
    unawaited(HapticFeedback.selectionClick());
    final duration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 280),
    );
    if (duration == Duration.zero) {
      _pageController.jumpToPage(_currentIndex - 1);
    } else {
      unawaited(
        _pageController.previousPage(
          duration: duration,
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final total = widget.steps.length;
    final isLast = _currentIndex >= total - 1;
    final ratio = total > 0 ? ((_currentIndex + 1) / total).clamp(0.0, 1.0) : 0.0;

    return Column(
      children: <Widget>[
        // Clean Focus progress header
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Step ${_currentIndex + 1} of $total',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelBold.copyWith(color: t.inkPrimary),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: SizedBox(
                        height: 6,
                        width: double.infinity,
                        child: ColoredBox(
                          color: t.surfaceRecessed,
                          child: AnimatedFractionallySizedBox(
                            duration: AppTheme.motionDuration(
                              context,
                              const Duration(milliseconds: 280),
                            ),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.centerLeft,
                            widthFactor: ratio,
                            child: ColoredBox(
                              color: widget.isDanger ? t.dangerCta : t.accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Material(
                color: t.surfaceRecessed,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    widget.onExitFocus();
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.minTapTarget,
                      minWidth: AppSpacing.minTapTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                      ),
                      child: Center(
                        child: Text(
                          'All steps',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelBold.copyWith(color: t.inkPrimary),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Swipeable distraction-free Focus Cards
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            itemCount: total,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              final step = widget.steps[index];
              final checked = widget.tickedSteps.contains(step.stepNumber);

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (widget.safetyWarning.trim().isNotEmpty) ...<Widget>[
                      MaskReveal(
                        key: ValueKey<String>('focus_warn_${step.stepNumber}'),
                        child: _PinnedWarningBanner(
                          warning: widget.safetyWarning.trim(),
                          isDanger: widget.isDanger,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    LedgerCard(
                      elevated: true,
                      borderRadius: 24.0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: 20.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          FollowThroughBlock(
                            key: ValueKey<String>('focus_head_${step.stepNumber}'),
                            delay: const Duration(milliseconds: 60),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.md,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: checked
                                              ? t.safeWash
                                              : t.accentWash,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          checked
                                              ? 'Completed · Step ${step.stepNumber}'
                                              : 'Step ${step.stepNumber}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: text.labelBold.copyWith(
                                            color: checked
                                                ? t.safe
                                                : t.onAccentWash,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                Text(
                                  step.title,
                                  style: text.screenTitle.copyWith(
                                    fontSize: 22,
                                    color: t.inkPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          FollowThroughBlock(
                            key: ValueKey<String>('focus_body_${step.stepNumber}'),
                            delay: const Duration(milliseconds: 120),
                            child: Text(
                              step.instruction,
                              style: text.body.copyWith(
                                fontSize: 16,
                                height: 1.55,
                                color: t.inkSecondary,
                              ),
                            ),
                          ),
                          if (step.hasTimer) ...<Widget>[
                            const SizedBox(height: AppSpacing.md),
                            FollowThroughBlock(
                              key: ValueKey<String>('focus_timer_${step.stepNumber}'),
                              delay: const Duration(milliseconds: 180),
                              child: CountdownTimerBox(
                                totalSeconds: step.timerSeconds!,
                                label: 'Wait timer · Step ${step.stepNumber}',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        // Thumb-zone lower-third primary action bar
        Container(
          color: t.canvas,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Row(
                children: <Widget>[
                  Material(
                    color: _currentIndex > 0
                        ? t.surfaceRecessed
                        : t.surfaceContainer,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _currentIndex > 0 ? _goPrevious : null,
                      child: SizedBox(
                        width: AppSpacing.minTapTarget,
                        height: AppSpacing.minTapTarget,
                        child: Icon(
                          AppIcons.back,
                          size: 20,
                          color:
                              _currentIndex > 0 ? t.inkPrimary : t.inkMuted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: KineticButton(
                      label: isLast
                          ? 'Finish Repair'
                          : 'Mark Done \u2192 Next Step',
                      icon: AppIcons.check,
                      variant: KineticButtonVariant.primary,
                      onPressed: _advanceOrFinish,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PinnedWarningBanner extends StatelessWidget {
  const _PinnedWarningBanner({
    required this.warning,
    required this.isDanger,
  });

  final String warning;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final bg = isDanger ? t.dangerWash : t.cautionWash;
    final fg = isDanger ? t.onDangerWash : t.caution;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              isDanger ? AppIcons.shieldAlert : AppIcons.danger,
              size: 18,
              color: fg,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              warning,
              style: text.bodyCompact.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
