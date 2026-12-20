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
import '../widgets/ledger_card.dart';
import '../widgets/repairit_toast.dart';
import '../widgets/safety_stop_panel.dart';
import '../widgets/status_badge.dart';
import '../widgets/tactile_pressable.dart';
import 'guide_detail_screen.dart';

/// Calm progressive-disclosure Yes / No / Not sure diagnostic decision tree.
///
/// Smoothly transitions between focal cards via [AnimatedSwitcher] (`180ms`),
/// exposes a collapsible visual hint drawer via [AnimatedSize], auto-saves
/// mid-tree progress, and enforces the crimson [SafetyStopPanel] on hazards.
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
    if (choice == DiagnosticChoice.yes) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _hasInteracted = true;
      _hintExpanded = false;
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
    _persistDraftState();
  }

  void _goBack() {
    if (!_session.canGoBack) return;
    HapticFeedback.selectionClick();
    setState(() {
      _hintExpanded = false;
      _session.goBack();
    });
    _persistDraftState();
  }

  void _reset() {
    HapticFeedback.selectionClick();
    setState(() {
      _hasInteracted = false;
      _hintExpanded = false;
      _session.reset();
    });
    _persistDraftState();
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
    HapticFeedback.lightImpact();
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
    final motionDuration = AppTheme.motionDuration(context);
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
          LayoutBuilder(
            builder: (context, constraints) {
              return Container(
                height: 3,
                width: double.infinity,
                color: t.hairline,
                alignment: Alignment.centerLeft,
                child: AnimatedContainer(
                  duration: motionDuration,
                  curve: Curves.easeOutCubic,
                  height: 3,
                  width: constraints.maxWidth * _session.progressRatio,
                  color: _session.isDangerStopped ? t.danger : t.accent,
                ),
              );
            },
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
                    StatusBadge.spec(
                      _session.isDangerStopped
                          ? 'SAFETY STOP'
                          : _session.isTerminal
                              ? 'COMPLETE'
                              : 'CHECK $stepNumber',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(widget.guide.title, style: text.screenTitle),
                const SizedBox(height: AppSpacing.lg),
                AnimatedSize(
                  duration: motionDuration,
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: (_session.activeNotSureHint != null &&
                          !_session.isDangerStopped)
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: LedgerCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            borderRadius: t.radiusButton,
                            color: t.cautionWash,
                            borderColor: t.cautionBorder,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Icon(
                                    AppIcons.info,
                                    size: 18,
                                    color: t.caution,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        'VISUAL CHECK HINT',
                                        style: text.eyebrow
                                            .copyWith(color: t.caution),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        _session.activeNotSureHint!,
                                        style: text.bodyCompact
                                            .copyWith(color: t.inkPrimary),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                AnimatedSwitcher(
                  duration: motionDuration,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.985, end: 1.0)
                            .animate(animation),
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
                      motionDuration: motionDuration,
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
    required Duration motionDuration,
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
        grain: true,
        color: isSafe ? t.accentWash : t.cautionWash,
        borderColor: isSafe ? t.accentBorder : t.cautionBorder,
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
            TactilePressable(
              borderRadius: BorderRadius.circular(t.radiusButton),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _openGuideSteps,
                  child: const Text('View repair steps'),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _copySummary,
                icon: const Icon(AppIcons.copy, size: 18),
                label: const Text('Copy summary'),
              ),
            ),
          ],
        ),
      );
    }

    return LedgerCard(
      elevated: true,
      grain: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('DIAGNOSTIC CHECK · STEP $stepNumber', style: text.eyebrow),
          const SizedBox(height: AppSpacing.sm),
          Text(node.question, style: text.sectionHeading),
          if (node.notSureHint.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            TactilePressable(
              onTap: () {
                setState(() => _hintExpanded = !_hintExpanded);
              },
              borderRadius: BorderRadius.circular(t.radiusControl),
              haptic: TactileHaptic.selection,
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTapTarget,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: t.surfaceRecessed,
                  borderRadius: BorderRadius.circular(t.radiusControl),
                  border: Border.all(color: t.hairline, width: 1),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(AppIcons.info, size: 16, color: t.inkSecondary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _hintExpanded
                            ? 'Hide visual inspection hint'
                            : 'How to inspect safely',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelBold.copyWith(color: t.inkSecondary),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _hintExpanded ? 0.5 : 0.0,
                      duration: motionDuration,
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        AppIcons.chevronDown,
                        size: 16,
                        color: t.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: motionDuration,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _hintExpanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: t.cautionWash,
                          borderRadius: BorderRadius.circular(t.radiusControl),
                          border: Border.all(color: t.cautionBorder, width: 1),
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
          TactilePressable(
            borderRadius: BorderRadius.circular(t.radiusButton),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _answer(DiagnosticChoice.yes),
                child: const Text('Yes'),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TactilePressable(
            borderRadius: BorderRadius.circular(t.radiusButton),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _answer(DiagnosticChoice.no),
                child: const Text('No'),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TactilePressable(
            borderRadius: BorderRadius.circular(t.radiusButton),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _answer(DiagnosticChoice.notSure),
                style: OutlinedButton.styleFrom(
                  backgroundColor: t.surfaceRecessed,
                  side: BorderSide(color: t.hairline, width: 1),
                ),
                child: const Text('Not sure'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
