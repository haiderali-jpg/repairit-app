import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../engine/engine.dart';
import '../../state/repair_provider.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import '../widgets/app_routes.dart';
import '../widgets/countdown_timer_box.dart';
import '../widgets/filter_pill.dart';
import '../widgets/kinetic_button.dart';
import '../widgets/ledger_card.dart';
import '../widgets/repairit_toast.dart';
import '../widgets/sheet_drag_handle.dart';
import '../widgets/status_badge.dart';
import '../widgets/tactile_pressable.dart';

/// Bold black-and-white technician sheet with a chunky `6px` Electric Orange
/// [AnimatedFractionallySizedBox] progress rail, tactile step cards with
/// scale-pop check circles, Carbon Black circular timer dial, and bottom CTA.
class GuideDetailScreen extends StatefulWidget {
  /// Creates a guide detail screen.
  const GuideDetailScreen({
    super.key,
    required this.guide,
    this.existingEntry,
    this.thumbnailPath,
  });

  /// Guide displayed on this screen.
  final RepairGuide guide;

  /// Optional existing log entry being resumed or updated.
  final RepairLogEntry? existingEntry;

  /// Optional local thumbnail captured during Photo Triage.
  final String? thumbnailPath;

  @override
  State<GuideDetailScreen> createState() => _GuideDetailScreenState();
}

class _GuideDetailScreenState extends State<GuideDetailScreen> {
  static const CostSafetyEvaluator _evaluator = CostSafetyEvaluator();
  static const Set<String> _mains220VCategories = <String>{
    'Cooling & AC',
    'Electrical & UPS',
    'Fans & Lighting',
    'Kitchen & Geyser',
    'Washing Machines',
    'Dispensers & Stabilizers',
  };

  late final Set<int> _tickedSteps;

  @override
  void initState() {
    super.initState();
    _tickedSteps = Set<int>.from(
      widget.existingEntry?.tickedSteps ?? const <int>[],
    );
  }

  double get _completionRatio {
    final total = widget.guide.repairSteps.length;
    if (total <= 0) return 0.0;
    return (_tickedSteps.length / total).clamp(0.0, 1.0);
  }

  void _toggleStep(int stepNumber) {
    unawaited(HapticFeedback.lightImpact());
    setState(() {
      if (_tickedSteps.contains(stepNumber)) {
        _tickedSteps.remove(stepNumber);
      } else {
        _tickedSteps.add(stepNumber);
      }
    });
  }

  Future<void> _copySummary() async {
    unawaited(HapticFeedback.lightImpact());
    final completed = widget.guide.repairSteps
        .where((s) => _tickedSteps.contains(s.stepNumber))
        .map((s) => 'Step ${s.stepNumber}: ${s.title}')
        .toList();

    final summary = _evaluator.buildTechnicianSummary(
      guide: widget.guide,
      completedChecks: completed,
      notes: widget.existingEntry?.notes,
    );
    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    showRepairItToast(
      context,
      'Summary copied to clipboard.',
      icon: AppIcons.copy,
    );
  }

  Future<void> _openSaveLogSheet() async {
    unawaited(HapticFeedback.lightImpact());
    final repair = context.read<RepairProvider>();
    final notesController = TextEditingController(
      text: widget.existingEntry?.notes ?? '',
    );
    var selectedStatus =
        widget.existingEntry?.status ?? RepairLogStatus.fixedDiy;

    final saved = await showRepairItBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setSheetState) {
            final text = modalContext.appText;
            final bottomInset = MediaQuery.of(modalContext).viewInsets.bottom;

            return SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg + bottomInset,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const SheetDragHandle(),
                      Text(
                        widget.existingEntry != null
                            ? 'Update repair log'
                            : 'Log repair outcome',
                        style: text.screenTitle,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text('Outcome status', style: text.labelBold),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: RepairLogStatus.values.map((status) {
                          return FilterPill(
                            label: status.label,
                            selected: selectedStatus == status,
                            onTap: () =>
                                setSheetState(() => selectedStatus = status),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text('Notes', style: text.labelBold),
                      const SizedBox(height: AppSpacing.sm),
                      TextField(
                        controller: notesController,
                        minLines: 2,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Optional note (part bought, tech quote)',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      KineticButton(
                        label: 'Save entry',
                        variant: KineticButtonVariant.primary,
                        onPressed: () =>
                            Navigator.of(modalContext).pop(true),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      KineticButton(
                        label: 'Copy summary',
                        icon: AppIcons.copy,
                        variant: KineticButtonVariant.surface,
                        onPressed: () {
                          Navigator.of(modalContext).pop(false);
                          unawaited(_copySummary());
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    final notesText = notesController.text.trim();
    notesController.dispose();

    if (saved == true) {
      final sortedSteps = _tickedSteps.toList()..sort();
      final entry = RepairLogEntry(
        id: widget.existingEntry?.id ??
            'log_${widget.guide.id}_${DateTime.now().millisecondsSinceEpoch}',
        guideId: widget.guide.id,
        guideTitle: widget.guide.title,
        category: widget.guide.category,
        status: selectedStatus,
        tickedSteps: sortedSteps,
        notes: notesText,
        thumbnailPath:
            widget.existingEntry?.thumbnailPath ?? widget.thumbnailPath,
        savedAt: DateTime.now(),
      );
      await repair.saveOrUpdateLogEntry(entry);
      unawaited(HapticFeedback.mediumImpact());
      if (!mounted) return;
      showRepairItToast(
        context,
        'Saved as "${selectedStatus.label}".',
        icon: AppIcons.check,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final repair = context.watch<RepairProvider>();
    final t = context.tokens;
    final text = context.appText;
    final cost = _evaluator.evaluateGuideCost(widget.guide);
    final bookmarked = repair.isBookmarked(widget.guide.id);
    final totalSteps = widget.guide.repairSteps.length;
    final showVoltage = _mains220VCategories.contains(widget.guide.category);
    final progressDuration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 360),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTapTarget,
            minHeight: AppSpacing.minTapTarget,
          ),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(AppIcons.back, size: AppIcons.size),
        ),
        title: const Text('Repair guide'),
        actions: <Widget>[
          IconButton(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTapTarget,
              minHeight: AppSpacing.minTapTarget,
            ),
            tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark guide',
            onPressed: () {
              unawaited(HapticFeedback.selectionClick());
              repair.toggleBookmark(widget.guide.id);
            },
            icon: Icon(
              bookmarked ? AppIcons.bookmarkActive : AppIcons.bookmark,
              size: AppIcons.size,
              color: bookmarked ? t.accent : t.inkPrimary,
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTapTarget,
              minHeight: AppSpacing.minTapTarget,
            ),
            tooltip: 'Copy summary',
            onPressed: _copySummary,
            icon: const Icon(AppIcons.copy, size: AppIcons.size),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          // Calm 5px Workshop Cobalt step completion bar
          Container(
            height: 5,
            width: double.infinity,
            color: t.surfaceRecessed,
            child: AnimatedFractionallySizedBox(
              duration: progressDuration,
              curve: Curves.easeOutCubic,
              alignment: Alignment.centerLeft,
              widthFactor: _completionRatio,
              child: ColoredBox(color: t.accent),
            ),
          ),
          Expanded(
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        widget.guide.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelBold.copyWith(color: t.inkMuted),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _tickedSteps.length == totalSteps &&
                                totalSteps > 0
                            ? t.safeWash
                            : t.surfaceRecessed,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _tickedSteps.length == totalSteps &&
                                  totalSteps > 0
                              ? t.safeBorder
                              : t.hairline,
                          width: 1.0,
                        ),
                      ),
                      child: Text(
                        '${_tickedSteps.length}/$totalSteps steps',
                        style: text.monoCaption.copyWith(
                          color: _tickedSteps.length == totalSteps &&
                                  totalSteps > 0
                              ? t.safe
                              : t.inkSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(widget.guide.title, style: text.screenTitle),
                const SizedBox(height: AppSpacing.md),
                LedgerCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  borderRadius: t.radiusButton,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      StatusBadge.safety(widget.guide.safetyLevel),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          '${widget.guide.skillTag.label} · ${widget.guide.estimatedMinutes} min · ${widget.guide.toolsNeeded.length} ${widget.guide.toolsNeeded.length == 1 ? 'tool' : 'tools'}${showVoltage ? ' · 220V' : ''}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.label.copyWith(color: t.inkSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                LedgerCard(
                  elevated: true,
                  color: t.surface,
                  borderColor: t.accentBorder,
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'DIY estimate',
                              style: text.labelBold.copyWith(
                                color: t.accentPressed,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              cost.diyRangeLabel,
                              style: text.cardTitle.copyWith(
                                color: t.inkPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1.0,
                        height: 36,
                        color: t.hairline,
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Technician quote',
                              style: text.labelBold.copyWith(
                                color: t.inkMuted,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              cost.techRangeLabel,
                              style: text.cardTitle.copyWith(
                                color: t.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.guide.safetyWarning.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  LedgerCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    borderRadius: t.radiusButton,
                    color: widget.guide.safetyLevel == SafetyLevel.danger
                        ? t.dangerWash
                        : t.accentWash,
                    borderColor: widget.guide.safetyLevel == SafetyLevel.danger
                        ? t.dangerBorder
                        : t.accentBorder,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            widget.guide.safetyLevel == SafetyLevel.danger
                                ? AppIcons.shieldAlert
                                : AppIcons.danger,
                            size: 18,
                            color:
                                widget.guide.safetyLevel == SafetyLevel.danger
                                    ? t.danger
                                    : t.accentPressed,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            widget.guide.safetyWarning,
                            style: text.bodyCompact
                                .copyWith(color: t.inkPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (widget.guide.toolsNeeded.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.xl),
                  Text('Tools needed', style: text.sectionHeading),
                  const SizedBox(height: AppSpacing.sm),
                  LedgerCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: List<Widget>.generate(
                        widget.guide.toolsNeeded.length,
                        (index) {
                          final tool = widget.guide.toolsNeeded[index];
                          return Padding(
                            padding: EdgeInsets.only(
                              top: index == 0 ? 0 : 6,
                              bottom:
                                  index == widget.guide.toolsNeeded.length - 1
                                      ? 0
                                      : 6,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.only(top: 7),
                                  child: Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: t.accent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    tool,
                                    style: text.bodyCompact
                                        .copyWith(color: t.inkPrimary),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Repair steps',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.sectionHeading,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '${_tickedSteps.length}/$totalSteps',
                      style: text.monoCaptionBold.copyWith(color: t.accent),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Column(
                  children: List<Widget>.generate(
                    widget.guide.repairSteps.length,
                    (index) {
                      final step = widget.guide.repairSteps[index];
                      final checked = _tickedSteps.contains(step.stepNumber);

                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index == widget.guide.repairSteps.length - 1
                              ? 0
                              : AppSpacing.md,
                        ),
                        child: _RepairStepCard(
                          step: step,
                          checked: checked,
                          onToggle: () => _toggleStep(step.stepNumber),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: t.surface,
          border: Border(top: BorderSide(color: t.hairline, width: 1.0)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: KineticButton(
                    label: widget.existingEntry != null
                        ? 'Update repair log'
                        : 'Save to repair log',
                    variant: KineticButtonVariant.primary,
                    onPressed: _openSaveLogSheet,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                TactilePressable(
                  onTap: _copySummary,
                  borderRadius: BorderRadius.circular(t.radiusButton),
                  child: Tooltip(
                    message: 'Copy summary',
                    child: Container(
                      width: AppSpacing.buttonHeight,
                      height: AppSpacing.buttonHeight,
                      decoration: BoxDecoration(
                        color: t.surfaceRecessed,
                        borderRadius: BorderRadius.circular(t.radiusButton),
                        border: Border.all(color: t.hairline, width: 1.0),
                      ),
                      child: Center(
                        child: Icon(
                          AppIcons.copy,
                          size: AppIcons.size,
                          color: t.inkPrimary,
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
    );
  }
}

class _RepairStepCard extends StatelessWidget {
  const _RepairStepCard({
    required this.step,
    required this.checked,
    required this.onToggle,
  });

  final RepairStep step;
  final bool checked;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final duration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 360),
    );

    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(t.radiusCard),
        border: Border.all(
          color: checked ? t.accent : t.hairline,
          width: checked ? 1.5 : 1.0,
        ),
        boxShadow: t.ambientShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(t.radiusCard),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onToggle,
          splashColor: t.accent.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AnimatedScale(
                      scale: checked ? 1.12 : 1.0,
                      duration: duration,
                      curve: Curves.easeOutBack,
                      child: AnimatedContainer(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: checked ? t.accent : t.surface,
                          border: Border.all(
                            color: checked ? t.accent : t.borderInteractive,
                            width: 1.25,
                          ),
                        ),
                        child: Center(
                          child: checked
                              ? Icon(
                                  AppIcons.check,
                                  size: 16,
                                  color: t.onAccent,
                                )
                              : Text(
                                  step.stepNumber.toString().padLeft(2, '0'),
                                  style: text.monoCaptionBold.copyWith(
                                    fontSize: 10,
                                    color: t.inkPrimary,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '${step.stepNumber}. ${step.title}',
                            style: text.cardTitle.copyWith(
                              color: checked ? t.inkMuted : t.inkPrimary,
                              decoration: checked
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              decorationColor: t.accent,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            step.instruction,
                            style: text.body.copyWith(
                              color: checked ? t.inkMuted : t.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (step.hasTimer)
                  CountdownTimerBox(
                    totalSeconds: step.timerSeconds!,
                    label: 'Wait timer · Step ${step.stepNumber}',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
