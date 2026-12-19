import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../engine/engine.dart';
import '../../services/services.dart';
import '../../state/repair_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/ledger_card.dart';
import '../widgets/safety_stop_panel.dart';
import '../widgets/status_badge.dart';
import 'guide_detail_screen.dart';

/// Interactive Yes / No / Not sure diagnostic decision-tree screen.
///
/// Auto-saves progress on every step and enforces the red [SafetyStopPanel]
/// whenever a `danger` terminal node is reached (hiding all DIY actions).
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
    setState(() {
      _session.goBack();
    });
    _persistDraftState();
  }

  void _reset() {
    setState(() {
      _hasInteracted = false;
      _session.reset();
    });
    _persistDraftState();
  }

  Future<void> _copySummary() async {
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Summary copied to clipboard.')),
    );
  }

  void _openGuideSteps() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => GuideDetailScreen(
          guide: widget.guide,
          thumbnailPath: widget.thumbnailPath,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = context.appText;
    final node = _session.currentNode;
    final emergencyCall = context.read<EmergencyCallService>();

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
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              StatusBadge.skill(widget.guide.skillTag),
              if (widget.errorCodeLabel != null)
                StatusBadge.code(widget.errorCodeLabel!),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(widget.guide.title, style: text.screenTitle),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.control),
            child: LinearProgressIndicator(
              value: _session.progressRatio,
              minHeight: 6,
              backgroundColor: AppColors.divider,
              color: _session.isDangerStopped
                  ? AppColors.negative
                  : AppColors.accent,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_session.activeNotSureHint != null &&
              !_session.isDangerStopped) ...<Widget>[
            LedgerCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              color: AppColors.cautionTint,
              borderColor: AppColors.caution,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    AppIcons.info,
                    size: AppIcons.size,
                    color: AppColors.caution,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Visual check hint',
                          style: text.labelBold
                              .copyWith(color: AppColors.caution),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _session.activeNotSureHint!,
                          style: text.bodyCompact
                              .copyWith(color: AppColors.inkPrimary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_session.isDangerStopped)
            SafetyStopPanel(
              reason: node.terminalSummary ??
                  'Possible electrical, fire, or gas hazard detected.',
              warningText: widget.guide.safetyWarning,
              emergencyCallService: emergencyCall,
              onCopySummary: _copySummary,
            )
          else if (_session.isTerminal)
            LedgerCard(
              color: node.terminalSeverity == SafetyLevel.safe
                  ? AppColors.positiveTint
                  : AppColors.cautionTint,
              borderColor: node.terminalSeverity == SafetyLevel.safe
                  ? AppColors.positive
                  : AppColors.caution,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  StatusBadge.safety(
                    node.terminalSeverity ?? SafetyLevel.caution,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    node.terminalSummary ?? 'Review the safe repair steps.',
                    style: text.body,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _openGuideSteps,
                      child: const Text('View repair steps'),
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
                ],
              ),
            )
          else
            LedgerCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(node.question, style: text.sectionHeading),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _answer(DiagnosticChoice.yes),
                      child: const Text('Yes'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => _answer(DiagnosticChoice.no),
                      child: const Text('No'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => _answer(DiagnosticChoice.notSure),
                      child: const Text('Not sure'),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              if (_session.canGoBack)
                TextButton.icon(
                  onPressed: _goBack,
                  icon: const Icon(AppIcons.back, size: AppIcons.size),
                  label: const Text('Back'),
                ),
              if (_hasInteracted)
                TextButton.icon(
                  onPressed: _reset,
                  icon: const Icon(AppIcons.refresh, size: AppIcons.size),
                  label: const Text('Restart check'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
