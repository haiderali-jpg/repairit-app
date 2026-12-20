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
import '../widgets/appliance_glyph.dart';
import '../widgets/appliance_morph_route.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/kinetic_button.dart';
import '../widgets/ledger_card.dart';
import '../widgets/repairit_toast.dart';
import '../widgets/safety_stop_panel.dart';
import '../widgets/status_badge.dart';
import 'diagnostic_tree_screen.dart';

/// High-contrast multimodal triage screen with a Carbon Black viewfinder frame,
/// Electric Orange `2.5px` corner reticles, offline text symptom check, demo
/// scenarios, and morphing handoff to diagnostic trees.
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

  late final TextEditingController _symptomController;
  bool _isAnalyzing = false;
  String? _statusBannerMessage;
  bool _isErrorBanner = false;
  bool? _lastCaptureFromCamera;
  TriageResult? _result;
  String? _lastPhotoPath;

  @override
  void initState() {
    super.initState();
    _symptomController = TextEditingController();
    _result = widget.initialResult;
  }

  @override
  void dispose() {
    _symptomController.dispose();
    super.dispose();
  }

  Future<void> _pickAndAnalyze(bool fromCamera) async {
    unawaited(HapticFeedback.lightImpact());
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
            'Could not access photo. Use the symptom box or Demo scenarios.';
        _isErrorBanner = false;
      });
      return;
    }

    final photoPath = pickResult.filePath!;
    setState(() {
      _lastPhotoPath = photoPath;
      _statusBannerMessage = null;
      _isErrorBanner = false;
    });

    final settings = context.read<SettingsProvider>();
    final repair = context.read<RepairProvider>();
    final gemini = context.read<GeminiTriageService>();

    if (settings.demoModeEnabled) {
      _runDemoScenario('demo_ac_e6');
      return;
    }

    setState(() => _isAnalyzing = true);
    try {
      final bytes = await File(photoPath).readAsBytes();
      final response = await gemini.triagePhotoWithEngine(
        imageBytes: bytes,
        guides: repair.guides,
        errorCodes: repair.errorCodes,
        demoModeEnabled: settings.demoModeEnabled,
        settingsApiKey: settings.userApiKey,
        userNote: _symptomController.text.trim(),
      );

      if (!mounted) return;
      if (response.triageResult != null) {
        setState(() {
          _result = response.triageResult;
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
    final query = _symptomController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _statusBannerMessage =
            'Describe a symptom or enter an error code first.';
        _isErrorBanner = false;
      });
      return;
    }

    final repair = context.read<RepairProvider>();
    final triage = _engine.triageText(query, repair.guides, repair.errorCodes);
    setState(() {
      _result = triage;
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
      _statusBannerMessage = null;
      _isErrorBanner = false;
    });
  }

  void _openMatch(TriageMatch match) {
    Navigator.of(context).push(
      ApplianceMorphRoute<void>(
        appliance: ApplianceKind.fromGuide(match.guide),
        originColor: context.tokens.accent,
        originRadius: context.tokens.radiusButton,
        builder: (_) => DiagnosticTreeScreen(
          guide: match.guide,
          errorCodeLabel: match.matchedErrorCode != null
              ? '${match.matchedErrorCode!.brand} ${match.matchedErrorCode!.code}'
              : null,
          thumbnailPath: _lastPhotoPath,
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
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: <Widget>[
            if (!settings.demoModeEnabled &&
                settings.activeKeySource == ApiKeySource.none) ...<Widget>[
              LedgerCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                borderRadius: t.radiusButton,
                color: t.accentWash,
                borderColor: t.accentBorder,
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
                            color: t.accentPressed,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Photo AI needs a Gemini key and internet. Text symptom triage and Demo Mode work fully offline.',
                            style:
                                text.bodyCompact.copyWith(color: t.inkPrimary),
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
                borderRadius: t.radiusButton,
                color: _isErrorBanner ? t.dangerWash : t.accentWash,
                borderColor: _isErrorBanner ? t.dangerBorder : t.accentBorder,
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
                            color: _isErrorBanner ? t.danger : t.accentPressed,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            _statusBannerMessage!,
                            style:
                                text.bodyCompact.copyWith(color: t.inkPrimary),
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
                          if (_lastCaptureFromCamera != null)
                            KineticButton(
                              label: 'Retry',
                              icon: AppIcons.refresh,
                              variant: KineticButtonVariant.surface,
                              fullWidth: false,
                              compact: true,
                              onPressed: _isAnalyzing
                                  ? null
                                  : () => _pickAndAnalyze(
                                        _lastCaptureFromCamera!,
                                      ),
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
            // Viewfinder + primary action block
            LedgerCard(
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _ViewfinderFrame(
                    photoPath: _lastPhotoPath,
                    isAnalyzing: _isAnalyzing,
                  ),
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
                          _isAnalyzing ? null : () => _pickAndAnalyze(true),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  KineticButton(
                    label: 'Choose from gallery',
                    icon: AppIcons.gallery,
                    variant: KineticButtonVariant.surface,
                    onPressed:
                        _isAnalyzing ? null : () => _pickAndAnalyze(false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('OFFLINE TEXT SYMPTOM CHECK', style: text.eyebrow),
            const SizedBox(height: AppSpacing.sm),
            LedgerCard(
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
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text('QUICK DEMO FAULTS', style: text.eyebrow),
                ),
                Text(
                  'OFFLINE',
                  style: text.eyebrow.copyWith(color: t.accent),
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
                        if (index > 0) const Divider(height: 1.5),
                        Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            onTap: () => _runDemoScenario(scenario.id),
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: isHazardDemo
                                          ? t.danger
                                          : t.inkPrimary,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: Center(
                                      child: isHazardDemo
                                          ? Icon(
                                              AppIcons.shieldAlert,
                                              size: 19,
                                              color: t.onAccent,
                                            )
                                          : ApplianceGlyph(
                                              kind: ApplianceKind.fromCategory(
                                                scenario.category,
                                              ),
                                              size: 24,
                                              color: t.onAccent,
                                              accentColor: t.accent,
                                              strokeWidth: 2.3,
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
                                    color: t.inkPrimary,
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
              _buildResultSection(_result!, emergencyCall),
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

    // Hard Safety Override: hides ALL DIY steps, matches, and AI fallbacks.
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
                if (index > 0) const Divider(height: 1.5),
                ApplianceMorphTile(
                  appliance: ApplianceKind.fromGuide(match.guide),
                  originColor: t.surface,
                  originRadius: 0,
                  borderRadius: BorderRadius.zero,
                  enablePressScale: false,
                  destinationBuilder: (_) => DiagnosticTreeScreen(
                    guide: match.guide,
                    errorCodeLabel: match.matchedErrorCode != null
                        ? '${match.matchedErrorCode!.brand} ${match.matchedErrorCode!.code}'
                        : null,
                    thumbnailPath: _lastPhotoPath,
                  ),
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
                            color: t.inkPrimary,
                          ),
                        ),
                      ],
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
        color: t.accentWash,
        borderColor: t.accentBorder,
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
                      style: text.monoDataBold.copyWith(color: t.accent),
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

class _ViewfinderFrame extends StatelessWidget {
  const _ViewfinderFrame({
    required this.photoPath,
    required this.isAnalyzing,
  });

  final String? photoPath;
  final bool isAnalyzing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final radius = BorderRadius.circular(t.radiusControl);

    File? photoFile;
    if (photoPath != null && photoPath!.trim().isNotEmpty) {
      try {
        final candidate = File(photoPath!.trim());
        if (candidate.existsSync()) {
          photoFile = candidate;
        }
      } on FileSystemException {
        photoFile = null;
      }
    }

    return Container(
      width: double.infinity,
      height: 152,
      decoration: BoxDecoration(
        color: t.instrumentSurface,
        borderRadius: radius,
        border: Border.all(color: t.instrumentBorder, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          if (photoFile != null)
            Positioned.fill(
              child: Image.file(
                photoFile,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            )
          else
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: t.accent,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Center(
                            child: Icon(
                              AppIcons.camera,
                              size: 20,
                              color: t.onAccent,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                isAnalyzing
                                    ? 'INSPECTING PHOTO...'
                                    : 'OPTICAL FAULT FRAME',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.eyebrow.copyWith(color: t.accent),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Capture display code, breaker panel, or fault indicator',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodyCompact.copyWith(
                                  color: t.instrumentInkPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _AccentReticlesPainter(color: t.accent),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccentReticlesPainter extends CustomPainter {
  const _AccentReticlesPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 12.0;
    const arm = 18.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    final left = inset;
    final top = inset;
    final right = size.width - inset;
    final bottom = size.height - inset;

    // Top-left
    canvas.drawLine(Offset(left, top + arm), Offset(left, top), paint);
    canvas.drawLine(Offset(left, top), Offset(left + arm, top), paint);
    // Top-right
    canvas.drawLine(Offset(right - arm, top), Offset(right, top), paint);
    canvas.drawLine(Offset(right, top), Offset(right, top + arm), paint);
    // Bottom-left
    canvas.drawLine(Offset(left, bottom - arm), Offset(left, bottom), paint);
    canvas.drawLine(Offset(left, bottom), Offset(left + arm, bottom), paint);
    // Bottom-right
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
  bool shouldRepaint(covariant _AccentReticlesPainter oldDelegate) =>
      oldDelegate.color != color;
}
