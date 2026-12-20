import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../engine/engine.dart';
import '../../services/services.dart';
import '../../state/repair_provider.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import '../widgets/kinetic_button.dart';
import '../widgets/ledger_card.dart';
import '../widgets/repairit_toast.dart';
import '../widgets/safety_stop_panel.dart';
import '../widgets/status_badge.dart';
import 'guide_detail_screen.dart';

/// Card-deck diagnostic decision tree screen with horizontal slide transitions,
/// chunky `6px` Electric Orange progress bar, mechanical `KineticButton` choices,
/// collapsible orange-accented hint drawer, and stark crimson/black safety stop.
class DiagnosticTreeScreen extends StatefulWidget {
  /// Creates a diagnostic tree screen for [guide].
  const DiagnosticTreeScreen({
    super.key,
    required this.guide,
    this.initialDraft,
    this.errorCodeLabel,
    this.thumbnailPath,
  });

  /// Guide whose decision tree will be traversed.
  final RepairGuide guide;

  /// Optional auto-saved draft to resume mid-tree.
  final DiagnosticDraft? initialDraft;

  /// Optional matched code/brand header (for example, `Gree E6`).
  final String? errorCodeLabel;

  /// Optional local thumbnail captured during Photo Triage.
  final String? thumbnailPath;

  @override
  State<DiagnosticTreeScreen> createState() => _DiagnosticTreeScreenState();
}

class _DiagnosticTreeScreenState extends State<DiagnosticTreeScreen> {
  static const CostSafetyEvaluator _evaluator = CostSafetyEvaluator();
  late DiagnosticSession _session;
  bool _hasInteracted = false;
  bool _hintExpanded = false;
  bool _isForward = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialDraft != null &&
        widget.initialDraft!.guideId == widget.guide.id) {
      _session = DiagnosticSession.fromDraft(widget.initialDraft!, widget.guide);
      _hasInteracted = _session.canGoBack;
    } else {
      _session = DiagnosticSession.start(widget.guide);
    }
  }

  Future<void> _persistDraftState() async {
    final repair = context.read<RepairProvider>();
    if (_session.isTerminal || !_hasInteracted) {
      if (repair.activeDraft?.guideId == widget.guide.id) {
        await repair.clearDraft();
      }
      return;
    }
    await repair.saveDraft(_session.toDraft());
  }

  void _answer(DiagnosticChoice choice) {
    setState(() {
      _hasInteracted = true;
      _hintExpanded = false;
      _isForward = true;
      switch (choice) {
        case DiagnosticChoice.yes:
          _session.answerYes();
          break;
        case DiagnosticChoice.no:
          _session.answerNo();
          break;
        case DiagnosticChoice.notSure:
          _session.answerNotSure();
          break;
      }
    });
    unawaited(_persistDraftState());
  }

  void _goBack() {
    if (!_session.canGoBack) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _hintExpanded = false;
      _isForward = false;
      _session.goBack();
    });
    unawaited(_persistDraftState());
  }

  void _reset() {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _hasInteracted = false;
      _hintExpanded = false;
      _isForward = false;
      _session.reset();
    });
    unawaited(_persistDraftState());
  }

  Future<void> _copySummary() async {
    unawaited(HapticFeedback.lightImpact());
    final completed = _session.history.map((record) {
      final node = widget.guide.nodeById(record.nodeId);
      final q = node?.question ?? record.nodeId;
      return '$q (${record.choice.name})';
    }).toList();

    final summary = _evaluator.buildTechnicianSummary(
      guide: widget.guide,
      errorCode: widget.errorCodeLabel,
      completedChecks: completed,
      isDangerStopped: _session.isDangerStopped,
    );
    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    showRepairItToast(
      context,
      'Summary copied to clipboard.',
      icon: AppIcons.copy,
    );
  }

  void _openGuideSteps() {
    Navigator.of(context).pushReplacement(
      AppTheme.route<void>(
        (_) => GuideDetailScreen(
          guide: widget.guide,
          thumbnailPath: widget.thumbnailPath,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final node = _session.currentNode;
    final emergencyCall = context.read<EmergencyCallService>();
    final slideDuration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 380),
    );
    final hintDuration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 380),
    );
    final stepNumber = (_session.history.length + 1).toString().padLeft(2, '0');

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
        title: const Text('Quick check'),
        actions: <Widget>[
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
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            // Chunky 6px Electric Orange / Crimson progress bar
            Container(
              height: 6,
              width: double.infinity,
              color: t.surfaceRecessed,
              child: AnimatedFractionallySizedBox(
                duration: slideDuration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.centerLeft,
                widthFactor: _session.progressRatio.clamp(0.0, 1.0),
                child: ColoredBox(
                  color: _session.isDangerStopped ? t.danger : t.accent,
                ),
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
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      StatusBadge.skill(widget.guide.skillTag),
                      if (widget.errorCodeLabel != null)
                        StatusBadge.code(widget.errorCodeLabel!),
                      StatusBadge(
                        label: _session.isDangerStopped
                            ? 'SAFETY STOP'
                            : _session.isTerminal
                                ? 'COMPLETE'
                                : 'CHECK $stepNumber',
                        useMono: true,
                        backgroundColor: _session.isDangerStopped
                            ? t.danger
                            : t.inkPrimary,
                        foregroundColor: t.onAccent,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(widget.guide.title, style: text.screenTitle),
                  const SizedBox(height: AppSpacing.lg),
                  AnimatedSize(
                    duration: hintDuration,
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: (_session.activeNotSureHint != null &&
                            !_session.isDangerStopped)
                        ? Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.md),
                            child: Container(
                              decoration: BoxDecoration(
                                color: t.accentWash,
                                borderRadius:
                                    BorderRadius.circular(t.radiusButton),
                                border: Border.all(
                                  color: t.accentBorder,
                                  width: 1.5,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    Container(width: 4, color: t.accent),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.all(
                                          AppSpacing.md,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              'VISUAL CHECK HINT',
                                              style: text.eyebrow
                                                  .copyWith(color: t.accent),
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.xs,
                                            ),
                                            Text(
                                              _session.activeNotSureHint!,
                                              style: text.bodyCompact.copyWith(
                                                color: t.inkPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  // Horizontal card-deck slide transition
                  AnimatedSwitcher(
                    duration: slideDuration,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, animation) {
                      final isIncoming = child.key ==
                          ValueKey<String>(
                            '${node.id}_${_session.isDangerStopped}_${_session.isTerminal}',
                          );
                      final beginOffset = isIncoming
                          ? Offset(_isForward ? 0.14 : -0.14, 0)
                          : Offset(_isForward ? -0.14 : 0.14, 0);
                      return SlideTransition(
                        position: Tween<Offset>(
                          begin: beginOffset,
                          end: Offset.zero,
                        ).animate(animation),
                        child: FadeTransition(
                          opacity: animation,
                          child: child,
                        ),
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey<String>(
                        '${node.id}_${_session.isDangerStopped}_${_session.isTerminal}',
                      ),
                      child: _buildFocalCard(
                        context: context,
                        node: node,
                        stepNumber: stepNumber,
                        emergencyCall: emergencyCall,
                        hintDuration: hintDuration,
                      ),
                    ),
                  ),
                  if (_session.canGoBack || _hasInteracted) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        if (_session.canGoBack)
                          TextButton.icon(
                            onPressed: _goBack,
                            icon: const Icon(AppIcons.back, size: 18),
                            label: const Text('Back'),
                          ),
                        if (_hasInteracted)
                          TextButton.icon(
                            onPressed: _reset,
                            icon: const Icon(AppIcons.refresh, size: 18),
                            label: const Text('Restart check'),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFocalCard({
    required BuildContext context,
    required DiagnosticNode node,
    required String stepNumber,
    required EmergencyCallService emergencyCall,
    required Duration hintDuration,
  }) {
    final t = context.tokens;
    final text = context.appText;

    if (_session.isDangerStopped) {
      return SafetyStopPanel(
        reason: node.terminalSummary ??
            'Possible electrical, fire, or gas hazard detected.',
        warningText: widget.guide.safetyWarning,
        emergencyCallService: emergencyCall,
        onCopySummary: _copySummary,
      );
    }

    if (_session.isTerminal) {
      final isSafe = node.terminalSeverity == SafetyLevel.safe;
      return LedgerCard(
        elevated: true,
        color: isSafe ? t.safeWash : t.accentWash,
        borderColor: isSafe ? t.safe : t.accent,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            StatusBadge.safety(node.terminalSeverity ?? SafetyLevel.caution),
            const SizedBox(height: AppSpacing.md),
            Text(
              node.terminalSummary ?? 'Review the safe repair steps.',
              style: text.body.copyWith(
                color: t.inkPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            KineticButton(
              label: 'View repair steps',
              variant: KineticButtonVariant.primary,
              onPressed: _openGuideSteps,
            ),
            const SizedBox(height: AppSpacing.sm),
            KineticButton(
              label: 'Copy summary',
              icon: AppIcons.copy,
              variant: KineticButtonVariant.surface,
              onPressed: _copySummary,
            ),
          ],
        ),
      );
    }

    return LedgerCard(
      elevated: true,
      selected: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'DIAGNOSTIC CHECK · STEP $stepNumber',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.eyebrow.copyWith(color: t.accent),
                ),
              ),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: t.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(node.question, style: text.sectionHeading),
          if (node.notSureHint.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Material(
              color: t.canvas,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(t.radiusControl),
                side: BorderSide(color: t.hairline, width: 1.5),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  unawaited(HapticFeedback.selectionClick());
                  setState(() => _hintExpanded = !_hintExpanded);
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.minTapTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(AppIcons.info, size: 16, color: t.accent),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            _hintExpanded
                                ? 'Hide visual inspection hint'
                                : 'How to inspect safely',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelBold.copyWith(color: t.inkPrimary),
                          ),
                        ),
                        AnimatedRotation(
                          turns: _hintExpanded ? 0.5 : 0.0,
                          duration: hintDuration,
                          curve: Curves.easeOutCubic,
                          child: Icon(
                            AppIcons.chevronDown,
                            size: 16,
                            color: t.inkPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: hintDuration,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _hintExpanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: t.accentWash,
                          borderRadius: BorderRadius.circular(t.radiusControl),
                          border: Border.all(
                            color: t.accentBorder,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          node.notSureHint,
                          style: text.bodyCompact.copyWith(color: t.inkPrimary),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          KineticButton(
            label: 'Yes',
            variant: KineticButtonVariant.primary,
            onPressed: () => _answer(DiagnosticChoice.yes),
          ),
          const SizedBox(height: AppSpacing.sm),
          KineticButton(
            label: 'No',
            variant: KineticButtonVariant.carbon,
            onPressed: () => _answer(DiagnosticChoice.no),
          ),
          const SizedBox(height: AppSpacing.sm),
          KineticButton(
            label: 'Not sure',
            variant: KineticButtonVariant.surface,
            onPressed: () => _answer(DiagnosticChoice.notSure),
          ),
        ],
      ),
    );
  }
}
