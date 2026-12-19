import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/repair_provider.dart';
import '../../state/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/ledger_card.dart';
import '../widgets/status_badge.dart';

/// Settings tab: Offline Demo Mode toggle, masked Gemini API key input,
/// active key source badge, key test ping, and compact Viva Helper controls.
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
    await settings.saveUserApiKey(_keyController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('API key preference saved locally.')),
    );
  }

  Future<void> _testKey(SettingsProvider settings) async {
    final input = _keyController.text.trim();
    if (input.isNotEmpty && input != settings.userApiKey) {
      await settings.saveUserApiKey(input);
    }
    await settings.testApiKey(input.isNotEmpty ? input : null);
  }

  Future<void> _confirmReset(RepairProvider repair) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      builder: (sheetContext) {
        final text = sheetContext.appText;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Reset local data?', style: text.screenTitle),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'This clears saved bookmarks, repair log entries, drafts, and thumbnails. Your API key setting stays saved.',
                  style: text.bodyCompact,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.negative,
                      foregroundColor: AppColors.accentInk,
                    ),
                    child: const Text('Reset data'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(false),
                    child: const Text('Cancel'),
                  ),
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Local repair data reset.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final repair = context.watch<RepairProvider>();
    final text = context.appText;
    final hasAnyKey = _keyController.text.trim().isNotEmpty ||
        settings.userApiKey.isNotEmpty ||
        settings.hasBuildTimeKey;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          LedgerCard(
            padding: EdgeInsets.zero,
            child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(AppRadii.container),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                title: Text('Offline Demo Mode', style: text.sectionHeading),
                subtitle: Text(
                  'Bypass network calls and use 4 built-in triage scenarios.',
                  style: text.bodyCompact,
                ),
                value: settings.demoModeEnabled,
                activeColor: AppColors.accent,
                onChanged: (value) => settings.setDemoMode(value),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Gemini photo AI key', style: text.sectionHeading),
          const SizedBox(height: AppSpacing.sm),
          LedgerCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text('Active source:', style: text.labelBold),
                    StatusBadge(
                      label: settings.activeKeySourceLabel,
                      backgroundColor:
                          settings.activeKeySource == ApiKeySource.none
                              ? AppColors.cautionTint
                              : AppColors.canvas,
                      foregroundColor:
                          settings.activeKeySource == ApiKeySource.none
                              ? AppColors.caution
                              : AppColors.inkPrimary,
                      borderColor:
                          settings.activeKeySource == ApiKeySource.none
                              ? AppColors.caution
                              : AppColors.divider,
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
                  decoration: InputDecoration(
                    hintText: 'Enter Gemini API key override',
                    prefixIcon: const Icon(
                      AppIcons.key,
                      size: AppIcons.size,
                      color: AppColors.inkMuted,
                    ),
                    suffixIcon: IconButton(
                      constraints: const BoxConstraints(
                        minWidth: AppSpacing.minTapTarget,
                        minHeight: AppSpacing.minTapTarget,
                      ),
                      tooltip: _obscureKey ? 'Show key' : 'Hide key',
                      onPressed: () {
                        setState(() => _obscureKey = !_obscureKey);
                      },
                      icon: Icon(
                        _obscureKey ? AppIcons.eye : AppIcons.eyeOff,
                        size: AppIcons.size,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (hasAnyKey)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: settings.isTestingKey
                          ? null
                          : () => _testKey(settings),
                      child: Text(
                        settings.isTestingKey ? 'Testing key...' : 'Test key',
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => _testKey(settings),
                      child: const Text('Test key'),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    OutlinedButton(
                      onPressed: () => _saveKey(settings),
                      child: const Text('Save key'),
                    ),
                    if (settings.userApiKey.isNotEmpty)
                      TextButton(
                        onPressed: () {
                          _keyController.clear();
                          settings.clearUserApiKey();
                        },
                        child: const Text('Clear override'),
                      ),
                  ],
                ),
                if (settings.lastKeyTestResult != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  const Divider(height: 1),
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
                            ? AppColors.positive
                            : AppColors.negative,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          settings.lastKeyTestResult!.message,
                          style: text.bodyCompact.copyWith(
                            color: settings.lastKeyTestResult!.isValid
                                ? AppColors.positive
                                : AppColors.negative,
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
          Text('Viva helper', style: text.sectionHeading),
          const SizedBox(height: AppSpacing.sm),
          LedgerCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(
                      AppIcons.database,
                      size: AppIcons.size,
                      color: AppColors.inkMuted,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        '${repair.guides.length} guides · ${repair.errorCodes.length} codes · 4 demo cases',
                        style: text.monoDataBold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () async {
                      await repair.seedSampleLog();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Seeded 3 sample repair log entries.'),
                        ),
                      );
                    },
                    child: const Text('Seed sample log'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _confirmReset(repair),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.negative,
                      side: const BorderSide(color: AppColors.negative),
                    ),
                    child: const Text('Reset local data'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
