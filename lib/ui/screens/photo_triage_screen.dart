import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../engine/engine.dart';
import '../../services/services.dart';
import '../../state/repair_provider.dart';
import '../../state/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/ledger_card.dart';
import '../widgets/safety_stop_panel.dart';
import '../widgets/status_badge.dart';
import 'diagnostic_tree_screen.dart';

/// Multimodal triage screen supporting Camera, Gallery, 4 offline Demo
/// scenarios, and an offline English + Roman Urdu text symptom box.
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
    final media = context.read<MediaService>();
    final pickResult =
        fromCamera ? await media.pickFromCamera() : await media.pickFromGallery();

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
              'Photo analysis failed. Run Offline Demo Mode instead.';
          _isErrorBanner =
              response.outcome.errorType != GeminiErrorType.missingApiKey;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusBannerMessage =
            'Could not read the selected image. Run Offline Demo Mode instead.';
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
      MaterialPageRoute<void>(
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
    final summary = <String>[
      'RepairIt Safety Summary',
      if (result.dangerTriggerReason != null) result.dangerTriggerReason!,
      if (result.aiSummary != null) 'Observation: ${result.aiSummary!}',
      'Emergency: Rescue ${SafetyConstants.rescueEmergencyNumber} / Gas ${SafetyConstants.gasEmergencyNumber}',
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Summary copied to clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final emergencyCall = context.read<EmergencyCallService>();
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
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          if (!settings.demoModeEnabled &&
              settings.activeKeySource == ApiKeySource.none) ...<Widget>[
            LedgerCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              color: AppColors.cautionTint,
              borderColor: AppColors.caution,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Icon(
                        AppIcons.wifiOff,
                        size: AppIcons.size,
                        color: AppColors.caution,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Photo AI needs a Gemini key and internet. Text symptom triage and Demo Mode work fully offline.',
                          style: text.bodyCompact
                              .copyWith(color: AppColors.inkPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      OutlinedButton(
                        onPressed: () => _runDemoScenario('demo_ac_e6'),
                        child: const Text('Run Offline Demo Mode'),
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
              color: _isErrorBanner
                  ? AppColors.negativeTint
                  : AppColors.cautionTint,
              borderColor:
                  _isErrorBanner ? AppColors.negative : AppColors.caution,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        _isErrorBanner ? AppIcons.danger : AppIcons.info,
                        size: AppIcons.size,
                        color: _isErrorBanner
                            ? AppColors.negative
                            : AppColors.caution,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          _statusBannerMessage!,
                          style: text.bodyCompact
                              .copyWith(color: AppColors.inkPrimary),
                        ),
                      ),
                    ],
                  ),
                  if (_isErrorBanner) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () => _runDemoScenario('demo_ac_e6'),
                      child: const Text('Run Offline Demo Mode'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (hasMatches)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _openMatch(_result!.matches.first),
                child: const Text(
                  'Open top match',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isAnalyzing ? null : () => _pickAndAnalyze(true),
                icon: const Icon(AppIcons.camera, size: AppIcons.size),
                label: Text(
                  _isAnalyzing ? 'Analyzing...' : 'Take photo',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isAnalyzing ? null : () => _pickAndAnalyze(false),
              icon: const Icon(AppIcons.gallery, size: AppIcons.size),
              label: const Text('Choose from gallery'),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Offline text symptom check', style: text.sectionHeading),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _symptomController,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'e.g., Gree AC E6, pankha slow hum, burnt DB smell',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _runTextTriage,
              icon: const Icon(AppIcons.search, size: AppIcons.size),
              label: const Text('Search symptom'),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Demo scenarios', style: text.sectionHeading),
          const SizedBox(height: AppSpacing.sm),
          LedgerCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: List<Widget>.generate(
                _demoService.scenarios.length,
                (index) {
                  final scenario = _demoService.scenarios[index];
                  return Column(
                    children: <Widget>[
                      if (index > 0) const Divider(height: 1),
                      InkWell(
                        onTap: () => _runDemoScenario(scenario.id),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                AppIcons.forCategory(scenario.category),
                                size: AppIcons.size,
                                color: AppColors.inkPrimary,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      scenario.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.bodyCompactBold,
                                    ),
                                    Text(
                                      scenario.subtitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.label,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                AppIcons.chevronRight,
                                size: AppIcons.size,
                                color: AppColors.inkMuted,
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
          if (_result != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xl),
            Text('Triage result', style: text.sectionHeading),
            const SizedBox(height: AppSpacing.sm),
            _buildResultSection(_result!, emergencyCall),
          ],
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildResultSection(
    TriageResult result,
    EmergencyCallService emergencyCall,
  ) {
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
        child: Column(
          children: List<Widget>.generate(result.matches.length, (index) {
            final match = result.matches[index];
            final pct = (match.score * 100).round().clamp(0, 100);
            return Column(
              children: <Widget>[
                if (index > 0) const Divider(height: 1),
                InkWell(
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
                                runSpacing: AppSpacing.xs,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  Text(
                                    '$pct%',
                                    style: text.monoDataBold.copyWith(
                                      color: AppColors.accent,
                                    ),
                                  ),
                                  StatusBadge.safety(match.guide.safetyLevel),
                                  Text(
                                    match.confidenceLabel,
                                    style: text.labelBold.copyWith(
                                      color: AppColors.inkSecondary,
                                    ),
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
                        const Icon(
                          AppIcons.chevronRight,
                          size: AppIcons.size,
                          color: AppColors.inkMuted,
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
        color: AppColors.cautionTint,
        borderColor: AppColors.caution,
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
              'No bundled local guide matched. Verify carefully or contact a qualified technician.',
              style: text.bodyCompact.copyWith(color: AppColors.inkPrimary),
            ),
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < result.unverifiedFallbackSteps.length; i++) ...<Widget>[
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('${i + 1}.', style: text.monoDataBold),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        result.unverifiedFallbackSteps[i],
                        style: text.bodyCompact
                            .copyWith(color: AppColors.inkPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('No local match found', style: text.sectionHeading),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Try describing the symptom with an appliance word (AC, fan, pankha, UPS, router, nal) or an error code.',
            style: text.bodyCompact,
          ),
        ],
      ),
    );
  }
}
