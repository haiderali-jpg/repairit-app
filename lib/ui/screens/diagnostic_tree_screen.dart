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
import '../widgets/app_routes.dart';
import '../widgets/kinetic_button.dart';
import '../widgets/ledger_card.dart';
import '../widgets/motion_primitives.dart';
import '../widgets/repairit_toast.dart';
import '../widgets/safety_stop_panel.dart';
import '../widgets/status_badge.dart';
import 'guide_detail_screen.dart';

/// Card-deck diagnostic decision tree screen with smooth directional card
/// glides (`320ms`, `Curves.easeOutCubic`, outgoing scales to `0.96`), soft
/// progress bar, tactile choices, collapsible inspection hint, and safety stop.
class DiagnosticTreeScreen extends StatefulWidget {
  /// Creates a diagnostic tree screen for [guide].
  const DiagnosticTreeScreen({
    super.key,
    required this.guide,
    this.initialDraft,
    this.errorCodeLabel,
    this.thumbnailPath,
    this.pinpointNormalized,
    this.sourceLabel = 'Offline Guide',
  });

  /// Guide whose decision tree will be traversed.
  final RepairGuide guide;

  /// Optional auto-saved draft to resume mid-tree.
  final DiagnosticDraft? initialDraft;

  /// Optional matched code/brand header (for example, `Gree E6`).
  final String? errorCodeLabel;

  /// Optional local thumbnail captured during Photo Triage.
  final String? thumbnailPath;

  /// Optional normalized pinpoint coordinate `[0..1, 0..1]` on [thumbnailPath].
  final Offset? pinpointNormalized;

  /// Tonal source pill label forwarded to [GuideDetailScreen].
  final String sourceLabel;

  @override
  State<DiagnosticTreeScreen> createState() => _DiagnosticTreeScreenState();
}

class _DiagnosticTreeScreenState extends State<DiagnosticTreeScreen>
    with SingleTickerProviderStateMixin {
  static const CostSafetyEvaluator _evaluator = CostSafetyEvaluator();
  late DiagnosticSession _session;
  late final AnimationController _copyFeedbackController;
  bool _hasInteracted = false;
  bool _hintExpanded = false;
  bool _isForward = true;
  bool _copiedRecently = false;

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

  void _openGuideSteps() {
    Navigator.of(context).pushReplacement(
      SlideLeftRoute<void>(
        builder: (_) => GuideDetailScreen(
          guide: widget.guide,
          thumbnailPath: widget.thumbnailPath,
          pinpointNormalized: widget.pinpointNormalized,
          sourceLabel: widget.sourceLabel,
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
    final glideDuration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 320),
    );
    final hintDuration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 200),
    );
    final stepNumber = (_session.history.length + 1).toString().padLeft(2, '0');
    final activeCardKey = ValueKey<String>(
      '${node.id}_${_session.isDangerStopped}_${_session.isTerminal}',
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
        title: const Text('Quick check'),
        actions: <Widget>[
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
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            // Calm 5px Workshop Cobalt / Crimson progress bar
            Container(
              height: 5,
              width: double.infinity,
              color: t.surfaceRecessed,
              child: AnimatedFractionallySizedBox(
                duration: glideDuration,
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
                key: PageStorageKey<String>(
                  'diagnostic_tree_${widget.guide.id}',
                ),
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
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
                            ? 'Safety stop'
                            : _session.isTerminal
                                ? 'Complete'
                                : 'Step $stepNumber',
                        backgroundColor: _session.isDangerStopped
                            ? t.dangerWash
                            : t.accentWash,
                        foregroundColor: _session.isDangerStopped
                            ? t.onDangerWash
                            : t.onAccentWash,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(widget.guide.title, style: text.screenTitle),
                  const SizedBox(height: AppSpacing.lg),
                  SnappyDisclosure(
                    expanded: _session.activeNotSureHint != null &&
                        !_session.isDangerStopped,
                    child: _session.activeNotSureHint != null &&
                            !_session.isDangerStopped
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
                                  width: 1.0,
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
                                              'What to look for',
                                              style: text.labelBold.copyWith(
                                                color: t.accentPressed,
                                              ),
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
                  // Card-Deck Glide: outgoing glides left + scales to 0.96, incoming slides right
                  AnimatedSwitcher(
                    duration: glideDuration,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, animation) {
                      final isIncoming = child.key == activeCardKey;
                      if (isIncoming) {
                        return SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(_isForward ? 0.22 : -0.22, 0.0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        );
                      }
                      return SlideTransition(
                        position: Tween<Offset>(
                          begin: Offset(_isForward ? -0.18 : 0.18, 0.0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.96, end: 1.0)
                              .animate(animation),
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: KeyedSubtree(
                      key: activeCardKey,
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
      return MaskReveal(
        child: SafetyStopPanel(
          reason: node.terminalSummary ??
              'Possible electrical, fire, or gas hazard detected.',
          warningText: widget.guide.safetyWarning,
          emergencyCallService: emergencyCall,
          onCopySummary: _copySummary,
        ),
      );
    }

    if (_session.isTerminal) {
      final isSafe = node.terminalSeverity == SafetyLevel.safe;
      return LedgerCard(
        elevated: true,
        color: isSafe ? t.safeWash : t.accentWash,
        borderColor: isSafe ? t.safeBorder : t.accentBorder,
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
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Step $stepNumber',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelBold.copyWith(color: t.accent),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(node.question, style: text.sectionHeading),
          if (node.notSureHint.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Material(
              color: t.surfaceContainer,
              borderRadius: BorderRadius.circular(t.radiusControl),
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
                                ? 'Hide inspection hint'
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
                            color: t.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SnappyDisclosure(
              expanded: _hintExpanded,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: t.accentWash,
                    borderRadius: BorderRadius.circular(t.radiusControl),
                  ),
                  child: Text(
                    node.notSureHint,
                    style: text.bodyCompact.copyWith(
                      color: t.onAccentWash,
                    ),
                  ),
                ),
              ),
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
