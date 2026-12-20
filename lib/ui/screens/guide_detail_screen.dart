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
import '../widgets/countdown_timer_box.dart';
import '../widgets/filter_pill.dart';
import '../widgets/ledger_card.dart';
import '../widgets/repairit_toast.dart';
import '../widgets/sheet_drag_handle.dart';
import '../widgets/status_badge.dart';
import '../widgets/tactile_pressable.dart';

/// Precision technician-sheet Guide Detail screen with a thin `3px` emerald
/// progress rail, tabular metadata strip, tactile step checklist, recessed
/// Instrument Timer Well, and thumb-friendly bottom-anchored action bar.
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
    HapticFeedback.lightImpact();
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

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setSheetState) {
            final t = modalContext.tokens;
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
                      Text('OUTCOME STATUS', style: text.eyebrow),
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
                      Text('FIELD NOTES', style: text.eyebrow),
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
                      TactilePressable(
                        borderRadius: BorderRadius.circular(t.radiusButton),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              Navigator.of(modalContext).pop(true);
                            },
                            child: const Text('Save entry'),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(modalContext).pop(false);
                            _copySummary();
                          },
                          icon: const Icon(AppIcons.copy, size: 18),
                          label: const Text('Copy summary'),
                        ),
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
    final progressDuration = AppTheme.motionDuration(context);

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
              HapticFeedback.selectionClick();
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
          LayoutBuilder(
            builder: (context, constraints) {
              return Container(
                height: 3,
                width: double.infinity,
                color: t.hairline,
                alignment: Alignment.centerLeft,
                child: AnimatedContainer(
                  duration: progressDuration,
                  curve: Curves.easeOutCubic,
                  height: 3,
                  width: constraints.maxWidth * _completionRatio,
                  color: t.accent,
                ),
              );
            },
          ),
          Expanded(
            child: ListView(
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
                        widget.guide.category.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.eyebrow,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '${_tickedSteps.length}/$totalSteps STEPS',
                      style: text.eyebrow.copyWith(
                        color: _tickedSteps.length == totalSteps &&
                                totalSteps > 0
                            ? t.accent
                            : t.inkSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(widget.guide.title, style: text.screenTitle),
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: t.surfaceRecessed,
                    borderRadius: BorderRadius.circular(t.radiusButton),
                    border: Border.all(color: t.hairline, width: 1),
                  ),
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      StatusBadge.skill(widget.guide.skillTag),
                      StatusBadge.safety(widget.guide.safetyLevel),
                      StatusBadge.spec(
                        '${widget.guide.estimatedMinutes} min',
                        icon: AppIcons.clock,
                      ),
                      StatusBadge.spec(
                        '${widget.guide.toolsNeeded.length} ${widget.guide.toolsNeeded.length == 1 ? 'tool' : 'tools'}',
                        icon: AppIcons.diagnose,
                      ),
                      if (showVoltage) StatusBadge.spec('220V', icon: AppIcons.electrical),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                LedgerCard(
                  elevated: true,
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('DIY RANGE', style: text.eyebrow),
                            const SizedBox(height: AppSpacing.xs),
                            Text(cost.diyRangeLabel, style: text.monoDataBold),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 36, color: t.hairline),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('TECHNICIAN RANGE', style: text.eyebrow),
                            const SizedBox(height: AppSpacing.xs),
                            Text(cost.techRangeLabel, style: text.monoDataBold),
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
                        : t.cautionWash,
                    borderColor: widget.guide.safetyLevel == SafetyLevel.danger
                        ? t.dangerBorder
                        : t.cautionBorder,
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
                                    : t.caution,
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
                  Text('TOOLS NEEDED', style: text.eyebrow),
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
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: t.inkMuted,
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: t.surfaceRecessed,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_tickedSteps.length}/$totalSteps',
                        style: text.monoCaptionBold.copyWith(
                          color: t.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                LedgerCard(
                  padding: EdgeInsets.zero,
                  elevated: true,
                  child: Column(
                    children: List<Widget>.generate(
                      widget.guide.repairSteps.length,
                      (index) {
                        final step = widget.guide.repairSteps[index];
                        final checked = _tickedSteps.contains(step.stepNumber);

                        return Column(
                          children: <Widget>[
                            if (index > 0) const Divider(height: 1),
                            _RepairStepRow(
                              step: step,
                              checked: checked,
                              onToggle: () => _toggleStep(step.stepNumber),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: t.navBar,
          border: Border(top: BorderSide(color: t.hairline, width: 1)),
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
                  child: TactilePressable(
                    borderRadius: BorderRadius.circular(t.radiusButton),
                    child: FilledButton(
                      onPressed: _openSaveLogSheet,
                      child: Text(
                        widget.existingEntry != null
                            ? 'Update repair log'
                            : 'Save to repair log',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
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
                        color: t.surface,
                        borderRadius: BorderRadius.circular(t.radiusButton),
                        border: Border.all(
                          color: t.borderInteractive,
                          width: 1,
                        ),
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

class _RepairStepRow extends StatelessWidget {
  const _RepairStepRow({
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
      const Duration(milliseconds: 140),
    );

    return TactilePressable(
      onTap: onToggle,
      borderRadius: BorderRadius.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  width: 26,
                  height: 26,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: checked ? t.accent : t.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: checked ? t.accent : t.borderInteractive,
                      width: 1.5,
                    ),
                  ),
                  child: checked
                      ? Center(
                          child: Icon(
                            AppIcons.check,
                            size: 16,
                            color: t.onAccent,
                          ),
                        )
                      : Center(
                          child: Text(
                            step.stepNumber.toString().padLeft(2, '0'),
                            style: text.monoCaptionBold.copyWith(
                              fontSize: 10,
                              color: t.inkMuted,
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
                          decorationColor: t.inkMuted,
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
    );
  }
}
