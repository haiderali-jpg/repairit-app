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
import '../widgets/motion_primitives.dart';
import '../widgets/pinpoint_photo_canvas.dart';
import '../widgets/repairit_toast.dart';
import '../widgets/sheet_drag_handle.dart';
import '../widgets/status_badge.dart';
import '../widgets/step_focus_card.dart';

/// Dedicated Material 3 Diagnosis / Guide Detail screen featuring:
/// - Compact scanned-photo thumbnail (with pinpoint marker & zoom) + source pill
/// - Tap-to-expand progressive disclosure panels (`Tools needed`,
///   `Difficulty & time`, `Why this happens`)
/// - Pinned high-contrast safety warning banner (zero modal popups)
/// - **Hybrid repair steps:** Scannable checklist rows switching cleanly into
///   distraction-free [StepFocusView] cards (`Mark Done → Next Step`)
class GuideDetailScreen extends StatefulWidget {
  /// Creates a guide detail screen.
  const GuideDetailScreen({
    super.key,
    required this.guide,
    this.existingEntry,
    this.thumbnailPath,
    this.pinpointNormalized,
    this.sourceLabel = 'Offline Guide',
  });

  /// Guide displayed on this screen.
  final RepairGuide guide;

  /// Optional existing log entry being resumed or updated.
  final RepairLogEntry? existingEntry;

  /// Optional local thumbnail captured during Photo Triage.
  final String? thumbnailPath;

  /// Optional normalized pinpoint coordinate `[0..1, 0..1]` on [thumbnailPath].
  final Offset? pinpointNormalized;

  /// Tonal source pill label (`Offline Guide`, `AI Assisted`, `Demo Mode`).
  final String sourceLabel;

  @override
  State<GuideDetailScreen> createState() => _GuideDetailScreenState();
}

class _GuideDetailScreenState extends State<GuideDetailScreen>
    with SingleTickerProviderStateMixin {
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
  late final AnimationController _copyFeedbackController;
  final Map<int, int> _stepPulseTicks = <int, int>{};
  int? _focusedStepIndex;
  bool _toolsExpanded = false;
  bool _difficultyExpanded = false;
  bool _whyExpanded = false;
  bool _saveSheetOpen = false;
  bool _copiedRecently = false;
  int _saveSuccessPulseTick = 0;

  @override
  void initState() {
    super.initState();
    _tickedSteps = Set<int>.from(
      widget.existingEntry?.tickedSteps ?? const <int>[],
    );
    _copyFeedbackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _copyFeedbackController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted && _copiedRecently) {
        setState(() => _copiedRecently = false);
      }
    });
  }

  @override
  void dispose() {
    _copyFeedbackController.dispose();
    super.dispose();
  }

  double get _completionRatio {
    final total = widget.guide.repairSteps.length;
    if (total <= 0) return 0.0;
    return (_tickedSteps.length / total).clamp(0.0, 1.0);
  }

  void _toggleStep(int stepNumber) {
    unawaited(HapticFeedback.mediumImpact());
    setState(() {
      if (_tickedSteps.contains(stepNumber)) {
        _tickedSteps.remove(stepNumber);
      } else {
        _tickedSteps.add(stepNumber);
        _stepPulseTicks[stepNumber] = (_stepPulseTicks[stepNumber] ?? 0) + 1;
      }
    });
  }

  void _markStepDone(int stepNumber) {
    setState(() {
      _tickedSteps.add(stepNumber);
    });
  }

  String _whyThisHappensText() {
    final terms = widget.guide.synonyms.isNotEmpty
        ? widget.guide.synonyms.take(3).join(', ')
        : widget.guide.keywords.take(3).join(', ');
    final base =
        'Common in ${widget.guide.category} units during voltage fluctuations, dust buildup, or worn components.';
    if (terms.isEmpty) return base;
    return '$base Typical signs include: $terms.';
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
    setState(() => _copiedRecently = true);
    if (!MediaQuery.of(context).disableAnimations) {
      _copyFeedbackController.forward(from: 0.0);
    } else {
      setState(() => _copiedRecently = false);
    }
    showRepairItToast(
      context,
      'Summary copied to clipboard.',
      icon: AppIcons.copy,
    );
  }

  Future<void> _openSaveLogSheet() async {
    final repair = context.read<RepairProvider>();
    final notesController = TextEditingController(
      text: widget.existingEntry?.notes ?? '',
    );
    var selectedStatus =
        widget.existingEntry?.status ?? RepairLogStatus.fixedDiy;

    setState(() => _saveSheetOpen = true);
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
                      FollowThroughBlock(
                        delay: const Duration(milliseconds: 50),
                        child: Text(
                          widget.existingEntry != null
                              ? 'Update repair log'
                              : 'Log repair outcome',
                          style: text.screenTitle,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FollowThroughBlock(
                        delay: const Duration(milliseconds: 100),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('Outcome status', style: text.labelBold),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: RepairLogStatus.values.map((status) {
                                return FilterPill(
                                  label: status.label,
                                  selected: selectedStatus == status,
                                  onTap: () => setSheetState(
                                    () => selectedStatus = status,
                                  ),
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
                                hintText:
                                    'Optional note (part bought, tech quote)',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      FollowThroughBlock(
                        delay: const Duration(milliseconds: 160),
                        child: Column(
                          children: <Widget>[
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
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (mounted) {
      setState(() => _saveSheetOpen = false);
    }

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
      setState(() => _saveSuccessPulseTick++);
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
    final isDanger = widget.guide.safetyLevel == SafetyLevel.danger;
    final inFocusMode = _focusedStepIndex != null;
    final effectivePhotoPath =
        widget.thumbnailPath ?? widget.existingEntry?.thumbnailPath;
    final switchDuration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 280),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTapTarget,
            minHeight: AppSpacing.minTapTarget,
          ),
          tooltip: 'Back',
          onPressed: () {
            if (inFocusMode) {
              unawaited(HapticFeedback.selectionClick());
              setState(() => _focusedStepIndex = null);
            } else {
              Navigator.of(context).pop();
            }
          },
          icon: const Icon(AppIcons.back, size: AppIcons.size),
        ),
        title: Text(inFocusMode ? 'Step focus' : 'Repair guide'),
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
            icon: BlurCrossfadeIcon(
              icon: _copiedRecently ? AppIcons.check : AppIcons.copy,
              iconKey: _copiedRecently,
              size: AppIcons.size,
              color: _copiedRecently ? t.safe : t.inkPrimary,
            ),
          ),
        ],
      ),
      body: StageFocusContainer(
        recessed: _saveSheetOpen,
        child: AnimatedSwitcher(
          duration: AppTheme.motionDuration(
            context,
            const Duration(milliseconds: 240),
          ),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.97, end: 1.0).animate(animation),
                child: child,
              ),
            );
          },
          child: inFocusMode
            ? StepFocusView(
                key: const ValueKey<String>('focus_mode'),
                steps: widget.guide.repairSteps,
                initialIndex: _focusedStepIndex!,
                tickedSteps: _tickedSteps,
                safetyWarning: widget.guide.safetyWarning,
                isDanger: isDanger,
                onMarkStepDone: _markStepDone,
                onExitFocus: () => setState(() => _focusedStepIndex = null),
                onFinish: () {
                  setState(() => _focusedStepIndex = null);
                  unawaited(_openSaveLogSheet());
                },
              )
            : Column(
                key: const ValueKey<String>('overview_mode'),
                children: <Widget>[
                  SizedBox(
                    height: 4,
                    width: double.infinity,
                    child: ColoredBox(
                      color: t.surfaceRecessed,
                      child: AnimatedFractionallySizedBox(
                        duration: switchDuration,
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.centerLeft,
                        widthFactor: _completionRatio,
                        child: ColoredBox(
                          color: isDanger ? t.dangerCta : t.accent,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      key: PageStorageKey<String>(
                        'guide_overview_${widget.guide.id}',
                      ),
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.xl,
                      ),
                      children: <Widget>[
                        // Header: optional scanned-photo thumbnail + title + source pill
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (effectivePhotoPath != null &&
                                effectivePhotoPath.trim().isNotEmpty) ...<Widget>[
                              PinpointThumbnail(
                                photoPath: effectivePhotoPath,
                                normalizedPoint: widget.pinpointNormalized,
                              ),
                              const SizedBox(width: AppSpacing.md),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: <Widget>[
                                      StatusBadge.source(widget.sourceLabel),
                                      StatusBadge.safety(
                                        widget.guide.safetyLevel,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    widget.guide.title,
                                    style: text.screenTitle,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        // Progressive disclosure panels (spacious tonal M3)
                        if (widget.guide.toolsNeeded.isNotEmpty) ...<Widget>[
                          _DisclosurePanel(
                            icon: AppIcons.diagnose,
                            title: 'Tools needed',
                            summary:
                                '${widget.guide.toolsNeeded.length} ${widget.guide.toolsNeeded.length == 1 ? 'item' : 'items'}',
                            expanded: _toolsExpanded,
                            onToggle: () => setState(
                              () => _toolsExpanded = !_toolsExpanded,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: widget.guide.toolsNeeded.map((tool) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        _DisclosurePanel(
                          icon: AppIcons.clock,
                          title: 'Difficulty & time',
                          summary:
                              '${widget.guide.skillTag.label} · ${widget.guide.estimatedMinutes} min',
                          expanded: _difficultyExpanded,
                          onToggle: () => setState(
                            () => _difficultyExpanded = !_difficultyExpanded,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          'DIY estimate',
                                          style: text.labelBold.copyWith(
                                            color: t.onAccentWash,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          cost.diyRangeLabel,
                                          style: text.cardTitle,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          'Technician quote',
                                          style: text.labelBold.copyWith(
                                            color: t.inkMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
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
                              if (showVoltage) ...<Widget>[
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  '220V mains appliance — isolate breaker before touching internal parts.',
                                  style: text.label
                                      .copyWith(color: t.inkSecondary),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _DisclosurePanel(
                          icon: AppIcons.info,
                          title: 'Why this happens',
                          summary: widget.guide.category,
                          expanded: _whyExpanded,
                          onToggle: () =>
                              setState(() => _whyExpanded = !_whyExpanded),
                          child: Text(
                            _whyThisHappensText(),
                            style:
                                text.bodyCompact.copyWith(color: t.inkPrimary),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        // Pinned high-contrast safety warning directly above steps
                        if (widget.guide.safetyWarning
                            .trim()
                            .isNotEmpty) ...<Widget>[
                          MaskReveal(
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(
                                color: isDanger ? t.dangerWash : t.cautionWash,
                                borderRadius: BorderRadius.circular(16.0),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Icon(
                                      isDanger
                                          ? AppIcons.shieldAlert
                                          : AppIcons.danger,
                                      size: 18,
                                      color:
                                          isDanger ? t.onDangerWash : t.caution,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      widget.guide.safetyWarning,
                                      style: text.bodyCompact.copyWith(
                                        color: isDanger
                                            ? t.onDangerWash
                                            : t.caution,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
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
                            Flexible(
                              flex: 0,
                              child: Text(
                                '${_tickedSteps.length}/$totalSteps done',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.monoCaptionBold.copyWith(
                                  color: t.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tap any step for large hands-busy Focus Mode.',
                          style: text.label.copyWith(color: t.inkMuted),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Column(
                          children: List<Widget>.generate(
                            widget.guide.repairSteps.length,
                            (index) {
                              final step = widget.guide.repairSteps[index];
                              final checked =
                                  _tickedSteps.contains(step.stepNumber);

                              return StaggeredListItem(
                                index: index,
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    bottom: index ==
                                            widget.guide.repairSteps.length - 1
                                        ? 0
                                        : AppSpacing.md,
                                  ),
                                  child: _RepairStepCard(
                                    step: step,
                                    checked: checked,
                                    pulseTick:
                                        _stepPulseTicks[step.stepNumber] ?? 0,
                                    onToggle: () =>
                                        _toggleStep(step.stepNumber),
                                    onOpenFocus: () {
                                      unawaited(
                                        HapticFeedback.selectionClick(),
                                      );
                                      setState(() => _focusedStepIndex = index);
                                    },
                                  ),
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
        ),
      ),
      bottomNavigationBar: inFocusMode
          ? null
          : Container(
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
                      Expanded(
                        child: SuccessPulse(
                          trigger: _saveSuccessPulseTick,
                          haloColor: t.accent,
                          child: KineticButton(
                            label: widget.existingEntry != null
                                ? 'Update repair log'
                                : 'Save to repair log',
                            variant: KineticButtonVariant.primary,
                            onPressed: _openSaveLogSheet,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Material(
                        color: t.surfaceRecessed,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _copySummary,
                          child: Tooltip(
                            message: 'Copy summary',
                            child: SizedBox(
                              width: AppSpacing.minTapTarget,
                              height: AppSpacing.minTapTarget,
                              child: BlurCrossfadeIcon(
                                icon: _copiedRecently
                                    ? AppIcons.check
                                    : AppIcons.copy,
                                iconKey: _copiedRecently,
                                size: AppIcons.size,
                                color: _copiedRecently ? t.safe : t.inkPrimary,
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

class _DisclosurePanel extends StatelessWidget {
  const _DisclosurePanel({
    required this.icon,
    required this.title,
    required this.summary,
    required this.expanded,
    required this.onToggle,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String summary;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final duration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 200),
    );

    return LedgerCard(
      padding: EdgeInsets.zero,
      tonal: true,
      borderRadius: 18.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InkWell(
            onTap: () {
              unawaited(HapticFeedback.selectionClick());
              onToggle();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.minTapTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(icon, size: 18, color: t.accent),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyCompactBold,
                          ),
                          if (!expanded)
                            Text(
                              summary,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.label.copyWith(color: t.inkMuted),
                            ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0.0,
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        AppIcons.chevronDown,
                        size: 18,
                        color: t.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SnappyDisclosure(
            expanded: expanded,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _RepairStepCard extends StatelessWidget {
  const _RepairStepCard({
    required this.step,
    required this.checked,
    required this.pulseTick,
    required this.onToggle,
    required this.onOpenFocus,
  });

  final RepairStep step;
  final bool checked;
  final int pulseTick;
  final VoidCallback onToggle;
  final VoidCallback onOpenFocus;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final duration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 280),
    );

    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: checked ? t.surfaceContainer : t.surface,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: checked ? null : t.ambientShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(t.radiusCard),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpenFocus,
          splashColor: t.accent.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Independent 48x48dp completion checkbox target
                    Semantics(
                      checked: checked,
                      button: true,
                      label: 'Mark step ${step.stepNumber} done',
                      child: InkWell(
                        onTap: onToggle,
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: AppSpacing.minTapTarget,
                          height: AppSpacing.minTapTarget,
                          child: Center(
                            child: SuccessPulse(
                              trigger: pulseTick,
                              haloColor: t.accent,
                              haloPadding: 8.0,
                              child: AnimatedContainer(
                                duration: duration,
                                curve: Curves.easeOutCubic,
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: checked ? t.accent : t.surfaceRecessed,
                                ),
                                child: Center(
                                  child: BlurCrossfadeContent(
                                    child: checked
                                        ? Icon(
                                            AppIcons.check,
                                            key: const ValueKey<String>(
                                              'step_check',
                                            ),
                                            size: 16,
                                            color: t.onAccent,
                                          )
                                        : Text(
                                            step.stepNumber
                                                .toString()
                                                .padLeft(2, '0'),
                                            key: ValueKey<String>(
                                              'step_num_${step.stepNumber}',
                                            ),
                                            style: text.monoCaptionBold.copyWith(
                                              fontSize: 11,
                                              color: t.inkPrimary,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10),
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
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Icon(
                        AppIcons.chevronRight,
                        size: 18,
                        color: t.inkMuted,
                      ),
                    ),
                  ],
                ),
                if (step.hasTimer)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    child: CountdownTimerBox(
                      totalSeconds: step.timerSeconds!,
                      label: 'Wait timer · Step ${step.stepNumber}',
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
