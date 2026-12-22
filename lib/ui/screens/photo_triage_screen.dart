import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../engine/engine.dart';
import '../../services/services.dart';
import '../../state/repair_provider.dart';
import '../../state/settings_provider.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import '../widgets/app_routes.dart';
import '../widgets/appliance_glyph.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/filter_pill.dart';
import '../widgets/kinetic_button.dart';
import '../widgets/ledger_card.dart';
import '../widgets/motion_primitives.dart';
import '../widgets/pinpoint_photo_canvas.dart';
import '../widgets/repairit_toast.dart';
import '../widgets/safety_stop_panel.dart';
import '../widgets/status_badge.dart';
import 'diagnostic_tree_screen.dart';

/// Material 3 **Snap & Pinpoint** Photo Triage screen built safely atop
/// `image_picker` (zero risky native camera plugin additions).
///
/// Immediately after picking or capturing a photo, freezes it inside
/// [PinpointPhotoCanvas] so the user can tap/drag to mark the broken part,
/// select a quick 3-word symptom chip, and tap **`Diagnose Issue`**.
class PhotoTriageScreen extends StatefulWidget {
  /// Creates the Photo Triage screen.
  const PhotoTriageScreen({
    super.key,
    required this.onOpenSettings,
    this.initialResult,
  });

  /// Navigates to the Settings tab when the user needs to enter a key.
  final VoidCallback onOpenSettings;

  /// Optional pre-populated triage result (useful for widget tests).
  final TriageResult? initialResult;

  @override
  State<PhotoTriageScreen> createState() => _PhotoTriageScreenState();
}

class _PhotoTriageScreenState extends State<PhotoTriageScreen> {
  static const DiagnosticEngine _engine = DiagnosticEngine();
  static const DemoModeService _demoService = DemoModeService();
  static const List<String> _quickSymptoms = <String>[
    "Won't turn on",
    'Leaking',
    'Strange noise',
    'Error code',
  ];

  late final TextEditingController _symptomController;
  bool _isAnalyzing = false;
  String? _statusBannerMessage;
  bool _isErrorBanner = false;
  bool? _lastCaptureFromCamera;
  TriageResult? _result;
  String? _lastPhotoPath;
  Offset? _pinpointNormalized;
  String? _selectedQuickSymptom;
  String _sourceLabel = 'Offline Guide';

  @override
  void initState() {
    super.initState();
    _symptomController = TextEditingController();
    _result = widget.initialResult;
    if (_result != null) {
      _sourceLabel = _result!.isFromAi ? 'AI Assisted' : 'Offline Guide';
    }
  }

  @override
  void dispose() {
    _symptomController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(bool fromCamera) async {
    unawaited(
      fromCamera ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact(),
    );
    _lastCaptureFromCamera = fromCamera;

    final media = context.read<MediaService>();
    final pickResult = fromCamera
        ? await media.pickFromCamera()
        : await media.pickFromGallery();

    if (!mounted) return;
    if (!pickResult.isSuccess) {
      if (pickResult.status == MediaPickStatus.cancelled) return;
      setState(() {
        _statusBannerMessage = pickResult.errorMessage ??
            'Could not access photo. Use the symptom box or Demo Mode.';
        _isErrorBanner = false;
      });
      return;
    }

    setState(() {
      _lastPhotoPath = pickResult.filePath!;
      _pinpointNormalized = null;
      _statusBannerMessage = null;
      _isErrorBanner = false;
      _result = null;
    });
  }

  Future<void> _analyzeFrozenPhoto() async {
    final photoPath = _lastPhotoPath;
    if (photoPath == null) return;
    unawaited(HapticFeedback.lightImpact());

    final settings = context.read<SettingsProvider>();
    final repair = context.read<RepairProvider>();
    final gemini = context.read<GeminiTriageService>();

    if (settings.demoModeEnabled) {
      _runDemoScenario('demo_ac_e6');
      return;
    }

    final noteParts = <String>[
      if (_selectedQuickSymptom != null) _selectedQuickSymptom!,
      if (_symptomController.text.trim().isNotEmpty)
        _symptomController.text.trim(),
      if (_pinpointNormalized != null)
        'Marked fault area at (${(_pinpointNormalized!.dx * 100).round()}%, ${(_pinpointNormalized!.dy * 100).round()}%)',
    ];
    final combinedNote = noteParts.join('. ');

    setState(() {
      _isAnalyzing = true;
      _statusBannerMessage = null;
      _isErrorBanner = false;
    });

    try {
      final bytes = await File(photoPath).readAsBytes();
      final response = await gemini.triagePhotoWithEngine(
        imageBytes: bytes,
        guides: repair.guides,
        errorCodes: repair.errorCodes,
        demoModeEnabled: settings.demoModeEnabled,
        settingsApiKey: settings.userApiKey,
        userNote: combinedNote,
      );

      if (!mounted) return;
      if (response.triageResult != null) {
        setState(() {
          _result = response.triageResult;
          _sourceLabel = 'AI Assisted';
          _statusBannerMessage = null;
          _isErrorBanner = false;
        });
      } else {
        setState(() {
          _statusBannerMessage = response.outcome.errorMessage ??
              'Photo analysis could not finish. Retry or run Offline Demo Mode.';
          _isErrorBanner =
              response.outcome.errorType != GeminiErrorType.missingApiKey;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusBannerMessage =
            'Could not read the selected image. Retry or run Offline Demo Mode.';
        _isErrorBanner = true;
      });
    } finally {
      if (mounted) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  void _runTextTriage() {
    unawaited(HapticFeedback.lightImpact());
    final query = _symptomController.text.trim();
    if (query.isEmpty && _selectedQuickSymptom == null) {
      setState(() {
        _statusBannerMessage =
            'Describe a symptom or enter an error code first.';
        _isErrorBanner = false;
      });
      return;
    }

    final combined = query.isNotEmpty ? query : _selectedQuickSymptom!;
    final repair = context.read<RepairProvider>();
    final triage = _engine.triageText(combined, repair.guides, repair.errorCodes);
    setState(() {
      _result = triage;
      _sourceLabel = 'Offline Guide';
      _statusBannerMessage = null;
      _isErrorBanner = false;
    });
  }

  void _runDemoScenario(String scenarioId) {
    unawaited(HapticFeedback.selectionClick());
    final repair = context.read<RepairProvider>();
    final triage =
        _demoService.runScenario(scenarioId, repair.guides, repair.errorCodes);
    setState(() {
      _result = triage;
      _sourceLabel = 'Demo Mode';
      _statusBannerMessage = null;
      _isErrorBanner = false;
    });
  }

  void _openMatch(TriageMatch match) {
    Navigator.of(context).push(
      SlideLeftRoute<void>(
        builder: (_) => DiagnosticTreeScreen(
          guide: match.guide,
          errorCodeLabel: match.matchedErrorCode != null
              ? '${match.matchedErrorCode!.brand} ${match.matchedErrorCode!.code}'
              : null,
          thumbnailPath: _lastPhotoPath,
          pinpointNormalized: _pinpointNormalized,
          sourceLabel: _sourceLabel,
        ),
      ),
    );
  }

  Future<void> _copyFallbackSummary(TriageResult result) async {
    unawaited(HapticFeedback.lightImpact());
    final summary = <String>[
      'RepairIt Safety Summary',
      if (result.dangerTriggerReason != null) result.dangerTriggerReason!,
      if (result.aiSummary != null) 'Observation: ${result.aiSummary!}',
      'Emergency: Rescue ${SafetyConstants.rescueEmergencyNumber} / Gas ${SafetyConstants.gasEmergencyNumber}',
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    showRepairItToast(
      context,
      'Summary copied to clipboard.',
      icon: AppIcons.copy,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final emergencyCall = context.read<EmergencyCallService>();
    final t = context.tokens;
    final text = context.appText;
    final hasMatches = _result != null &&
        !_result!.hardStopDanger &&
        _result!.hasLocalMatch;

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
        title: const Text('Photo triage'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          key: const PageStorageKey<String>('photo_triage_scroll'),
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
            if (!settings.demoModeEnabled &&
                settings.activeKeySource == ApiKeySource.none) ...<Widget>[
              LedgerCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                borderRadius: 18.0,
                color: t.accentWash,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            AppIcons.wifiOff,
                            size: 18,
                            color: t.onAccentWash,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Photo AI needs a Gemini key and internet. Text symptom triage and Demo Mode work fully offline.',
                            style: text.bodyCompact
                                .copyWith(color: t.onAccentWash),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: <Widget>[
                        KineticButton(
                          label: 'Run Offline Demo Mode',
                          variant: KineticButtonVariant.surface,
                          fullWidth: false,
                          compact: true,
                          onPressed: () => _runDemoScenario('demo_ac_e6'),
                        ),
                        TextButton(
                          onPressed: widget.onOpenSettings,
                          child: const Text('Open Settings'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_statusBannerMessage != null) ...<Widget>[
              LedgerCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                borderRadius: 18.0,
                color: _isErrorBanner ? t.dangerWash : t.accentWash,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            _isErrorBanner ? AppIcons.danger : AppIcons.info,
                            size: 18,
                            color: _isErrorBanner
                                ? t.onDangerWash
                                : t.onAccentWash,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            _statusBannerMessage!,
                            style: text.bodyCompact.copyWith(
                              color: _isErrorBanner
                                  ? t.onDangerWash
                                  : t.onAccentWash,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_isErrorBanner) ...<Widget>[
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: <Widget>[
                          KineticButton(
                            label: 'Retry',
                            icon: AppIcons.refresh,
                            variant: KineticButtonVariant.surface,
                            fullWidth: false,
                            compact: true,
                            onPressed: _isAnalyzing
                                ? null
                                : () {
                                    if (_lastPhotoPath != null) {
                                      unawaited(_analyzeFrozenPhoto());
                                    } else if (_lastCaptureFromCamera != null) {
                                      unawaited(
                                        _pickPhoto(_lastCaptureFromCamera!),
                                      );
                                    }
                                  },
                          ),
                          KineticButton(
                            label: 'Run Offline Demo Mode',
                            variant: KineticButtonVariant.surface,
                            fullWidth: false,
                            compact: true,
                            onPressed: () => _runDemoScenario('demo_ac_e6'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            // Snap & Pinpoint Capture / Freeze Review Card
            LedgerCard(
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (_lastPhotoPath != null) ...<Widget>[
                    PinpointPhotoCanvas(
                      photoPath: _lastPhotoPath!,
                      normalizedPoint: _pinpointNormalized,
                      onPointChanged: (pt) =>
                          setState(() => _pinpointNormalized = pt),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Quick symptom',
                      style: text.labelBold.copyWith(color: t.inkSecondary),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: _quickSymptoms.map((symptom) {
                        return FilterPill(
                          label: symptom,
                          selected: _selectedQuickSymptom == symptom,
                          onTap: () {
                            setState(() {
                              _selectedQuickSymptom =
                                  _selectedQuickSymptom == symptom
                                      ? null
                                      : symptom;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _symptomController,
                      maxLines: 1,
                      decoration: const InputDecoration(
                        hintText: 'Optional 3-word detail (e.g., loud hum)',
                      ),
                    ),
                    if (_isAnalyzing) ...<Widget>[
                      const SizedBox(height: AppSpacing.sm),
                      InlineProgressBar(
                        progress: 0.68,
                        color: t.accent,
                        height: 4.0,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    KineticButton(
                      label: _isAnalyzing ? 'Diagnosing...' : 'Diagnose Issue',
                      icon: _isAnalyzing ? AppIcons.clock : AppIcons.search,
                      variant: KineticButtonVariant.primary,
                      onPressed: _isAnalyzing ? null : _analyzeFrozenPhoto,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: KineticButton(
                            label: 'Retake',
                            icon: AppIcons.camera,
                            variant: KineticButtonVariant.surface,
                            compact: true,
                            onPressed:
                                _isAnalyzing ? null : () => _pickPhoto(true),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: KineticButton(
                            label: 'Gallery',
                            icon: AppIcons.gallery,
                            variant: KineticButtonVariant.surface,
                            compact: true,
                            onPressed:
                                _isAnalyzing ? null : () => _pickPhoto(false),
                          ),
                        ),
                      ],
                    ),
                  ] else ...<Widget>[
                    _CaptureShellCard(isAnalyzing: _isAnalyzing),
                    const SizedBox(height: AppSpacing.md),
                    if (hasMatches)
                      KineticButton(
                        label: 'Open top match',
                        variant: KineticButtonVariant.primary,
                        onPressed: () => _openMatch(_result!.matches.first),
                      )
                    else
                      KineticButton(
                        label: _isAnalyzing ? 'Analyzing...' : 'Take photo',
                        icon: AppIcons.camera,
                        variant: KineticButtonVariant.primary,
                        onPressed:
                            _isAnalyzing ? null : () => _pickPhoto(true),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    KineticButton(
                      label: 'Choose from gallery',
                      icon: AppIcons.gallery,
                      variant: KineticButtonVariant.surface,
                      onPressed: _isAnalyzing ? null : () => _pickPhoto(false),
                    ),
                  ],
                  if (_lastPhotoPath != null && hasMatches) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    KineticButton(
                      label: 'Open top match',
                      variant: KineticButtonVariant.primary,
                      onPressed: () => _openMatch(_result!.matches.first),
                    ),
                  ],
                ],
              ),
            ),
            if (_lastPhotoPath == null) ...<Widget>[
              const SizedBox(height: AppSpacing.xl),
              Text('Or describe what happened', style: text.sectionHeading),
              const SizedBox(height: AppSpacing.sm),
              LedgerCard(
                elevated: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TextField(
                      controller: _symptomController,
                      minLines: 2,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText:
                            'e.g., Gree AC E6, pankha slow hum, burnt DB smell',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    KineticButton(
                      label: 'Search symptom',
                      icon: AppIcons.search,
                      variant: KineticButtonVariant.carbon,
                      onPressed: _runTextTriage,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text('Try a sample fault', style: text.sectionHeading),
                ),
                Text(
                  'Offline',
                  style: text.labelBold.copyWith(color: t.accent),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            LedgerCard(
              padding: EdgeInsets.zero,
              elevated: true,
              child: Column(
                children: List<Widget>.generate(
                  _demoService.scenarios.length,
                  (index) {
                    final scenario = _demoService.scenarios[index];
                    final isHazardDemo = scenario.payload.safetyHazard;
                    return Column(
                      children: <Widget>[
                        if (index > 0)
                          Divider(
                            height: 1.0,
                            indent: 68,
                            color: t.hairline,
                          ),
                        Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            onTap: () => _runDemoScenario(scenario.id),
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: isHazardDemo
                                          ? t.dangerWash
                                          : t.accentWash,
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Center(
                                      child: isHazardDemo
                                          ? Icon(
                                              AppIcons.shieldAlert,
                                              size: 19,
                                              color: t.onDangerWash,
                                            )
                                          : ApplianceGlyph(
                                              kind: ApplianceKind.fromCategory(
                                                scenario.category,
                                              ),
                                              size: 24,
                                              color: t.onAccentWash,
                                              accentColor: t.accent,
                                              strokeWidth: 2.2,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          scenario.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: text.bodyCompactBold.copyWith(
                                            color: isHazardDemo
                                                ? t.danger
                                                : t.inkPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          scenario.subtitle,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: text.label,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Icon(
                                    AppIcons.chevronRight,
                                    size: 18,
                                    color: t.inkMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            if (_result != null) ...<Widget>[
              const SizedBox(height: AppSpacing.xl),
              Text('Triage result', style: text.sectionHeading),
              const SizedBox(height: AppSpacing.sm),
              MaskReveal(
                key: ValueKey<Object>(
                  '${_result!.hardStopDanger}_${_result!.matches.length}_${_result!.aiSummary ?? ''}',
                ),
                child: _buildResultSection(_result!, emergencyCall),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultSection(
    TriageResult result,
    EmergencyCallService emergencyCall,
  ) {
    final t = context.tokens;
    final text = context.appText;

    if (result.hardStopDanger) {
      return SafetyStopPanel(
        reason: result.dangerTriggerReason ??
            'Safety hazard detected. Stop before attempting any repair.',
        warningText: result.aiSummary,
        emergencyCallService: emergencyCall,
        onCopySummary: () => _copyFallbackSummary(result),
      );
    }

    if (result.hasLocalMatch) {
      return LedgerCard(
        padding: EdgeInsets.zero,
        elevated: true,
        selected: true,
        child: Column(
          children: List<Widget>.generate(result.matches.length, (index) {
            final match = result.matches[index];
            final pct = (match.score * 100).round().clamp(0, 100);
            return Column(
              children: <Widget>[
                if (index > 0) Divider(height: 1.0, color: t.hairline),
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    splashColor: t.accent.withValues(alpha: 0.08),
                    onTap: () => _openMatch(match),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: <Widget>[
                                    StatusBadge(
                                      label: '$pct%',
                                      useMono: true,
                                      backgroundColor: t.accent,
                                      foregroundColor: t.onAccent,
                                    ),
                                    StatusBadge.safety(match.guide.safetyLevel),
                                    Text(
                                      match.confidenceLabel,
                                      style: text.labelBold
                                          .copyWith(color: t.inkSecondary),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  match.guide.title,
                                  style: text.sectionHeading,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Why this matched: ${match.matchReason}',
                                  style: text.bodyCompact,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.xs),
                            child: Icon(
                              AppIcons.chevronRight,
                              size: 18,
                              color: t.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      );
    }

    if (result.unverifiedFallbackSteps.isNotEmpty) {
      return LedgerCard(
        color: t.cautionWash,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            StatusBadge.caution('Unverified AI suggestion'),
            if (result.aiSummary != null) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(result.aiSummary!, style: text.body),
            ],
            const SizedBox(height: AppSpacing.sm),
            Text(
              'No bundled offline manual matched. Verify carefully or contact a qualified technician.',
              style: text.bodyCompact.copyWith(color: t.inkPrimary),
            ),
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < result.unverifiedFallbackSteps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${i + 1}.',
                      style: text.monoDataBold.copyWith(color: t.caution),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        result.unverifiedFallbackSteps[i],
                        style: text.bodyCompact.copyWith(color: t.inkPrimary),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    return const EmptyStateCard(
      icon: AppIcons.bookOpen,
      title: 'No local match found',
      message:
          'Describe the symptom with an appliance word (AC, fan, pankha, UPS, router, nal) or an error code.',
    );
  }
}

class _CaptureShellCard extends StatelessWidget {
  const _CaptureShellCard({required this.isAnalyzing});

  final bool isAnalyzing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    return Container(
      width: double.infinity,
      height: 152,
      decoration: BoxDecoration(
        color: t.instrumentSurface,
        borderRadius: BorderRadius.circular(18.0),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: t.instrumentWell,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: Icon(
                      AppIcons.camera,
                      size: 22,
                      color: Color(0xFF93C5FD),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        isAnalyzing
                            ? 'Checking photo...'
                            : 'Snap the display or fault',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.cardTitle.copyWith(
                          color: t.instrumentInkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Then tap the broken part on the frozen photo to pinpoint it.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyCompact.copyWith(
                          color: t.instrumentInkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _CornerReticlesPainter(color: Color(0xFF68A8EB)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CornerReticlesPainter extends CustomPainter {
  const _CornerReticlesPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 12.0;
    const arm = 18.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const left = inset;
    const top = inset;
    final right = size.width - inset;
    final bottom = size.height - inset;

    canvas.drawLine(Offset(left, top + arm), Offset(left, top), paint);
    canvas.drawLine(Offset(left, top), Offset(left + arm, top), paint);
    canvas.drawLine(Offset(right - arm, top), Offset(right, top), paint);
    canvas.drawLine(Offset(right, top), Offset(right, top + arm), paint);
    canvas.drawLine(Offset(left, bottom - arm), Offset(left, bottom), paint);
    canvas.drawLine(Offset(left, bottom), Offset(left + arm, bottom), paint);
    canvas.drawLine(
      Offset(right - arm, bottom),
      Offset(right, bottom),
      paint,
    );
    canvas.drawLine(
      Offset(right, bottom - arm),
      Offset(right, bottom),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerReticlesPainter oldDelegate) =>
      oldDelegate.color != color;
}
