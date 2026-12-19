import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../engine/engine.dart';
import '../../state/repair_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/countdown_timer_box.dart';
import '../widgets/ledger_card.dart';
import '../widgets/status_badge.dart';

/// Full guide detail screen with PKR range strip, tools, checklist with
/// selection haptics, inline wait timer, Copy summary, bookmark, and log sheet.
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
  late final Set<int> _tickedSteps;

  @override
  void initState() {
    super.initState();
    _tickedSteps = Set<int>.from(widget.existingEntry?.tickedSteps ?? const <int>[]);
  }

  void _toggleStep(int stepNumber) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_tickedSteps.contains(stepNumber)) {
        _tickedSteps.remove(stepNumber);
      } else {
        _tickedSteps.add(stepNumber);
      }
    });
  }

  Future<void> _copySummary() async {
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Summary copied to clipboard.')),
    );
  }

  Future<void> _openSaveLogSheet() async {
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
            final text = modalContext.appText;
            final bottomInset = MediaQuery.of(modalContext).viewInsets.bottom;

            return Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg + bottomInset,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      widget.existingEntry != null
                          ? 'Update repair log'
                          : 'Save to repair log',
                      style: text.screenTitle,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Status', style: text.labelBold),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: RepairLogStatus.values.map((status) {
                        final active = selectedStatus == status;
                        return InkWell(
                          borderRadius:
                              BorderRadius.circular(AppRadii.control),
                          onTap: () =>
                              setSheetState(() => selectedStatus = status),
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: AppSpacing.minTapTarget,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.accent
                                  : AppColors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.control),
                              border: Border.all(
                                color: active
                                    ? AppColors.accent
                                    : AppColors.borderInteractive,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  status.label,
                                  style: active
                                      ? text.bodyCompactBold.copyWith(
                                          color: AppColors.accentInk,
                                        )
                                      : text.bodyCompact.copyWith(
                                          color: AppColors.inkPrimary,
                                        ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: notesController,
                      minLines: 2,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Optional note (part bought, tech quote)',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () =>
                            Navigator.of(modalContext).pop(true),
                        child: const Text('Save entry'),
                      ),
                    ),
                  ],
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
      await HapticFeedback.mediumImpact();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved as "${selectedStatus.label}".')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final repair = context.watch<RepairProvider>();
    final text = context.appText;
    final cost = _evaluator.evaluateGuideCost(widget.guide);
    final bookmarked = repair.isBookmarked(widget.guide.id);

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
            onPressed: () => repair.toggleBookmark(widget.guide.id),
            icon: Icon(
              bookmarked ? AppIcons.bookmarkActive : AppIcons.bookmark,
              size: AppIcons.size,
              color: bookmarked ? AppColors.accent : AppColors.inkPrimary,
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
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              StatusBadge.skill(widget.guide.skillTag),
              StatusBadge.safety(widget.guide.safetyLevel),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(widget.guide.title, style: text.screenTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${widget.guide.category} - ${widget.guide.estimatedMinutes} min',
            style: text.label,
          ),
          const SizedBox(height: AppSpacing.lg),
          LedgerCard(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('DIY range', style: text.label),
                      const SizedBox(height: AppSpacing.xs),
                      Text(cost.diyRangeLabel, style: text.monoDataBold),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: AppColors.divider,
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Technician range', style: text.label),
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
              color: widget.guide.safetyLevel == SafetyLevel.danger
                  ? AppColors.negativeTint
                  : AppColors.cautionTint,
              borderColor: widget.guide.safetyLevel == SafetyLevel.danger
                  ? AppColors.negative
                  : AppColors.caution,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    AppIcons.danger,
                    size: AppIcons.size,
                    color: widget.guide.safetyLevel == SafetyLevel.danger
                        ? AppColors.negative
                        : AppColors.caution,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.guide.safetyWarning,
                      style: text.bodyCompact
                          .copyWith(color: AppColors.inkPrimary),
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
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: widget.guide.toolsNeeded
                    .map(
                      (tool) => Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: Text('- $tool', style: text.bodyCompact),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text('Repair steps', style: text.sectionHeading),
          const SizedBox(height: AppSpacing.sm),
          LedgerCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: List<Widget>.generate(
                widget.guide.repairSteps.length,
                (index) {
                  final step = widget.guide.repairSteps[index];
                  final checked = _tickedSteps.contains(step.stepNumber);

                  return Column(
                    children: <Widget>[
                      if (index > 0) const Divider(height: 1),
                      InkWell(
                        onTap: () => _toggleStep(step.stepNumber),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: checked
                                          ? AppColors.accent
                                          : AppColors.surface,
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.control,
                                      ),
                                      border: Border.all(
                                        color: checked
                                            ? AppColors.accent
                                            : AppColors.borderInteractive,
                                      ),
                                    ),
                                    child: checked
                                        ? const Icon(
                                            AppIcons.check,
                                            size: AppIcons.size,
                                            color: AppColors.accentInk,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          '${step.stepNumber}. ${step.title}',
                                          style: text.sectionHeading.copyWith(
                                            color: checked
                                                ? AppColors.inkMuted
                                                : AppColors.inkPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          step.instruction,
                                          style: text.bodyCompact.copyWith(
                                            color: checked
                                                ? AppColors.inkMuted
                                                : AppColors.inkSecondary,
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
                                  label: 'Wait timer (${step.stepNumber})',
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _openSaveLogSheet,
              child: Text(
                widget.existingEntry != null
                    ? 'Update repair log'
                    : 'Save to repair log',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _copySummary,
              icon: const Icon(AppIcons.copy, size: AppIcons.size),
              label: const Text('Copy summary'),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
