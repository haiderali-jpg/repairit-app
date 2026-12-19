import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/repair_provider.dart';
import '../../state/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'codes_tab.dart';
import 'diagnose_tab.dart';
import 'log_tab.dart';
import 'settings_tab.dart';

/// Root 4-tab navigation shell starting directly on `Diagnose`.
class HomeShell extends StatefulWidget {
  /// Creates the home shell.
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  bool _shownCorruptionSnackBar = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeShowCorruptionNotice();
  }

  void _maybeShowCorruptionNotice() {
    if (_shownCorruptionSnackBar) return;
    final repair = context.read<RepairProvider>();
    final settings = context.read<SettingsProvider>();
    if (!repair.didRecoverFromCorruption && !settings.didRecoverFromCorruption) {
      return;
    }

    _shownCorruptionSnackBar = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      repair.dismissCorruptionNotice();
      settings.dismissCorruptionNotice();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Saved local data could not be read and was reset.'),
        ),
      );
    });
  }

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <Widget>[
      DiagnoseTab(onOpenSettings: () => _selectTab(3)),
      const CodesTab(),
      LogTab(onBrowseGuides: () => _selectTab(0)),
      const SettingsTab(),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: AppTheme.motionDuration(context),
        child: KeyedSubtree(
          key: ValueKey<int>(_selectedIndex),
          child: tabs[_selectedIndex],
        ),
      ),
      bottomNavigationBar: _FlatBottomBar(
        selectedIndex: _selectedIndex,
        onTap: _selectTab,
      ),
    );
  }
}

class _FlatBottomBar extends StatelessWidget {
  const _FlatBottomBar({
    required this.selectedIndex,
    required this.onTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const items = <({String label, IconData icon})>[
      (label: 'Diagnose', icon: AppIcons.diagnose),
      (label: 'Codes', icon: AppIcons.codes),
      (label: 'Log', icon: AppIcons.log),
      (label: 'Settings', icon: AppIcons.settings),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.divider, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List<Widget>.generate(items.length, (index) {
              final item = items[index];
              final isActive = index == selectedIndex;
              final fg = isActive ? AppColors.accent : AppColors.inkMuted;

              return Expanded(
                child: InkWell(
                  onTap: () => onTap(index),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Container(
                        width: 24,
                        height: 2,
                        color: isActive ? AppColors.accent : Colors.transparent,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Icon(item.icon, size: AppIcons.size, color: fg),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: isActive
                            ? context.appText.labelBold.copyWith(color: fg)
                            : context.appText.label.copyWith(color: fg),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
