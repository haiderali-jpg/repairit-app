import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../state/repair_provider.dart';
import '../../state/settings_provider.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import '../widgets/repairit_toast.dart';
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
      showRepairItToast(
        context,
        'Saved local data could not be read and was reset.',
        icon: AppIcons.info,
      );
    });
  }

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    HapticFeedback.selectionClick();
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
        duration: AppTheme.motionDuration(
          context,
          const Duration(milliseconds: 160),
        ),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeOutCubic,
        child: KeyedSubtree(
          key: ValueKey<int>(_selectedIndex),
          child: tabs[_selectedIndex],
        ),
      ),
      bottomNavigationBar: _InstrumentBottomBar(
        selectedIndex: _selectedIndex,
        onTap: _selectTab,
      ),
    );
  }
}

class _InstrumentBottomBar extends StatelessWidget {
  const _InstrumentBottomBar({
    required this.selectedIndex,
    required this.onTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final duration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 150),
    );

    const items = <({String label, IconData icon})>[
      (label: 'Diagnose', icon: AppIcons.diagnose),
      (label: 'Codes', icon: AppIcons.codes),
      (label: 'Log', icon: AppIcons.log),
      (label: 'Settings', icon: AppIcons.settings),
    ];

    return Container(
      decoration: BoxDecoration(
        color: t.navBar,
        border: Border(
          top: BorderSide(color: t.hairline, width: 1),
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
              final fg = isActive ? t.accent : t.inkMuted;

              return Expanded(
                child: Semantics(
                  selected: isActive,
                  button: true,
                  label: item.label,
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: () => onTap(index),
                      splashColor: t.accent.withValues(alpha: 0.06),
                      highlightColor: t.accent.withValues(alpha: 0.04),
                      child: SizedBox(
                        height: 64,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            AnimatedContainer(
                              duration: duration,
                              curve: Curves.easeOutCubic,
                              width: isActive ? 20 : 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color:
                                    isActive ? t.accent : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Icon(item.icon, size: AppIcons.size, color: fg),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: isActive
                                  ? text.navLabelActive.copyWith(color: fg)
                                  : text.navLabel.copyWith(color: fg),
                            ),
                          ],
                        ),
                      ),
                    ),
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
