import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../state/repair_provider.dart';
import '../../state/settings_provider.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import '../widgets/app_routes.dart';
import '../widgets/kinetic_button.dart';
import '../widgets/ledger_card.dart';
import '../widgets/repairit_toast.dart';
import '../widgets/sheet_drag_handle.dart';
import '../widgets/status_badge.dart';

/// Material 3 Settings tab featuring:
/// - Accessible **Appearance** `SegmentedButton<ThemeMode>` (`System`, `Light`, `Dark`)
/// - Offline Demo Mode switch
/// - Balanced equal-height (`48dp`) side-by-side `Test key` / `Save key` pills
/// - Archive stats, sample seeding, and safe bottom-sheet data reset
class SettingsTab extends StatefulWidget {
  /// Creates the Settings tab.
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late final TextEditingController _keyController;
  bool _obscureKey = true;
  bool _didInitText = false;

  @override
  void initState() {
    super.initState();
    _keyController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitText) {
      _didInitText = true;
      _keyController.text = context.read<SettingsProvider>().userApiKey;
    }
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _saveKey(SettingsProvider settings) async {
    unawaited(HapticFeedback.lightImpact());
    await settings.saveUserApiKey(_keyController.text);
    if (!mounted) return;
    showRepairItToast(
      context,
      'API key preference saved locally.',
      icon: AppIcons.check,
    );
  }

  Future<void> _testKey(SettingsProvider settings) async {
    unawaited(HapticFeedback.lightImpact());
    final input = _keyController.text.trim();
    if (input.isNotEmpty && input != settings.userApiKey) {
      await settings.saveUserApiKey(input);
    }
    await settings.testApiKey(input.isNotEmpty ? input : null);
  }

  Future<void> _confirmReset(RepairProvider repair) async {
    final confirmed = await showRepairItBottomSheet<bool>(
      context: context,
      builder: (sheetContext) {
        final text = sheetContext.appText;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SheetDragHandle(),
                Text('Reset local data?', style: text.screenTitle),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'This clears saved bookmarks, repair log entries, drafts, and thumbnails. Your API key and theme preference stay saved.',
                  style: text.bodyCompact,
                ),
                const SizedBox(height: AppSpacing.lg),
                KineticButton(
                  label: 'Reset data',
                  variant: KineticButtonVariant.danger,
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                ),
                const SizedBox(height: AppSpacing.sm),
                KineticButton(
                  label: 'Cancel',
                  variant: KineticButtonVariant.surface,
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed == true) {
      await repair.resetLocalData();
      if (!mounted) return;
      showRepairItToast(
        context,
        'Local repair data reset.',
        icon: AppIcons.check,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final repair = context.watch<RepairProvider>();
    final t = context.tokens;
    final text = context.appText;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: <Widget>[
            Text('Settings', style: text.screenDisplay),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Appearance',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.sectionHeading,
            ),
            const SizedBox(height: AppSpacing.sm),
            LedgerCard(
              elevated: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Choose a calm light theme or comfortable dark mode for dim spaces.',
                    style: text.bodyCompact,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const <ButtonSegment<ThemeMode>>[
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          label: Text(
                            'System',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          label: Text(
                            'Light',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          label: Text(
                            'Dark',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      selected: <ThemeMode>{settings.themeMode},
                      onSelectionChanged: (selection) {
                        if (selection.isEmpty) return;
                        unawaited(HapticFeedback.selectionClick());
                        unawaited(settings.setThemeMode(selection.first));
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Offline mode',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.sectionHeading,
            ),
            const SizedBox(height: AppSpacing.sm),
            LedgerCard(
              padding: EdgeInsets.zero,
              elevated: true,
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                title: Text('Offline Demo Mode', style: text.cardTitle),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'Bypass network calls and run 4 built-in fault scenarios locally.',
                    style: text.bodyCompact,
                  ),
                ),
                value: settings.demoModeEnabled,
                onChanged: (value) {
                  unawaited(HapticFeedback.selectionClick());
                  unawaited(settings.setDemoMode(value));
                },
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Photo AI (optional)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.sectionHeading,
            ),
            const SizedBox(height: AppSpacing.sm),
            LedgerCard(
              elevated: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        'Active source',
                        style: text.labelBold.copyWith(color: t.inkSecondary),
                      ),
                      StatusBadge(
                        label: settings.activeKeySourceLabel,
                        backgroundColor:
                            settings.activeKeySource == ApiKeySource.none
                                ? t.surfaceRecessed
                                : t.accentWash,
                        foregroundColor:
                            settings.activeKeySource == ApiKeySource.none
                                ? t.inkSecondary
                                : t.onAccentWash,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _keyController,
                    obscureText: _obscureKey,
                    enableSuggestions: false,
                    autocorrect: false,
                    onChanged: (_) => setState(() {}),
                    style: text.monoData.copyWith(color: t.inkPrimary),
                    decoration: InputDecoration(
                      hintText: 'Enter Gemini API key override',
                      prefixIcon: Icon(
                        AppIcons.key,
                        size: AppIcons.size,
                        color: t.accent,
                      ),
                      suffixIcon: IconButton(
                        constraints: const BoxConstraints(
                          minWidth: AppSpacing.minTapTarget,
                          minHeight: AppSpacing.minTapTarget,
                        ),
                        tooltip: _obscureKey ? 'Show key' : 'Hide key',
                        onPressed: () {
                          unawaited(HapticFeedback.selectionClick());
                          setState(() => _obscureKey = !_obscureKey);
                        },
                        icon: Icon(
                          _obscureKey ? AppIcons.eye : AppIcons.eyeOff,
                          size: AppIcons.size,
                          color: t.inkMuted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: KineticButton(
                          label: settings.isTestingKey ? 'Testing...' : 'Test key',
                          variant: KineticButtonVariant.surface,
                          compact: true,
                          height: 48,
                          onPressed: settings.isTestingKey
                              ? null
                              : () => _testKey(settings),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: KineticButton(
                          label: 'Save key',
                          variant: KineticButtonVariant.primary,
                          compact: true,
                          height: 48,
                          onPressed: () => _saveKey(settings),
                        ),
                      ),
                    ],
                  ),
                  if (settings.userApiKey.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () {
                          unawaited(HapticFeedback.selectionClick());
                          _keyController.clear();
                          unawaited(settings.clearUserApiKey());
                        },
                        child: const Text('Clear override'),
                      ),
                    ),
                  ],
                  if (settings.lastKeyTestResult != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
                    Divider(height: 1.0, color: t.hairline),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          settings.lastKeyTestResult!.isValid
                              ? AppIcons.shieldCheck
                              : AppIcons.danger,
                          size: AppIcons.size,
                          color: settings.lastKeyTestResult!.isValid
                              ? t.safe
                              : t.danger,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            settings.lastKeyTestResult!.message,
                            style: text.bodyCompact.copyWith(
                              color: settings.lastKeyTestResult!.isValid
                                  ? t.safe
                                  : t.danger,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Offline archive & data',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.sectionHeading,
            ),
            const SizedBox(height: AppSpacing.sm),
            LedgerCard(
              padding: EdgeInsets.zero,
              elevated: true,
              child: Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: t.accentWash,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Center(
                            child: Icon(
                              AppIcons.database,
                              size: 18,
                              color: t.onAccentWash,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('Bundled offline library', style: text.label),
                              const SizedBox(height: 2),
                              Text(
                                '${repair.guides.length} guides · ${repair.errorCodes.length} codes · 4 demo cases',
                                style: text.cardTitle.copyWith(fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1.0, color: t.hairline),
                  _SettingsActionRow(
                    icon: AppIcons.fileText,
                    label: 'Seed sample log',
                    subtitle: 'Load 3 realistic 220V repair entries',
                    onTap: () async {
                      unawaited(HapticFeedback.lightImpact());
                      await repair.seedSampleLog();
                      if (!context.mounted) return;
                      showRepairItToast(
                        context,
                        'Seeded 3 sample repair log entries.',
                        icon: AppIcons.check,
                      );
                    },
                  ),
                  Divider(height: 1.0, color: t.hairline),
                  _SettingsActionRow(
                    icon: AppIcons.delete,
                    label: 'Reset local data',
                    subtitle: 'Clear bookmarks, drafts, and log entries',
                    destructive: true,
                    onTap: () => _confirmReset(repair),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsActionRow extends StatelessWidget {
  const _SettingsActionRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final fg = destructive ? t.danger : t.inkPrimary;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  icon,
                  size: AppIcons.size,
                  color: destructive ? t.danger : t.inkSecondary,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyCompactBold.copyWith(color: fg),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.label,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  AppIcons.chevronRight,
                  size: 18,
                  color: destructive ? t.danger : t.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
