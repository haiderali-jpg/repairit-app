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
import '../widgets/repairit_toast.dart';
import 'codes_tab.dart';
import 'diagnose_tab.dart';
import 'log_tab.dart';
import 'settings_tab.dart';

/// Root 4-tab navigation shell featuring a non-overlapping directional tab
/// transition (eliminating ghosted cross-fade text) and a calm Midnight Slate
/// (`#1F2937`) floating dock with a Workshop Cobalt (`#2B6CB0`) active pill.
class HomeShell extends StatefulWidget {
  /// Creates the home shell.
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  int _slideDirection = 1;
  bool _shownCorruptionSnackBar = false;
  late final AnimationController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _slideDirection = index > _selectedIndex ? 1 : -1;
      _selectedIndex = index;
    });
    if (!MediaQuery.of(context).disableAnimations) {
      _tabController.forward(from: 0.0);
    } else {
      _tabController.value = 1.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <Widget>[
      DiagnoseTab(onOpenSettings: () => _selectTab(3)),
      const CodesTab(),
      LogTab(onBrowseGuides: () => _selectTab(0)),
      const SettingsTab(),
    ];

    final activeTab = KeyedSubtree(
      key: ValueKey<int>(_selectedIndex),
      child: tabs[_selectedIndex],
    );

    return Scaffold(
      // Single active tab only — crisp 180ms horizontal nudge, zero overlapping ghost text.
      body: AnimatedBuilder(
        animation: _tabController,
        child: activeTab,
        builder: (context, child) {
          final v = _tabController.value;
          if (v >= 0.999) {
            return child!;
          }
          final curved = Curves.easeOutCubic.transform(v);
          final dx = (1.0 - curved) * 16.0 * _slideDirection;
          final opacity = 0.25 + (0.75 * curved);
          return Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(dx, 0),
              child: child,
            ),
          );
        },
      ),
      bottomNavigationBar: _FloatingSlateDock(
        selectedIndex: _selectedIndex,
        onTap: _selectTab,
      ),
    );
  }
}

class _FloatingSlateDock extends StatelessWidget {
  const _FloatingSlateDock({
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
      const Duration(milliseconds: 220),
    );

    const items = <({String label, IconData icon})>[
      (label: 'Diagnose', icon: AppIcons.diagnose),
      (label: 'Codes', icon: AppIcons.codes),
      (label: 'Log', icon: AppIcons.log),
      (label: 'Settings', icon: AppIcons.settings),
    ];

    return ColoredBox(
      color: t.canvas,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Container(
            height: 64,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: t.navBar,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: t.instrumentBorder, width: 1.0),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x181E2631),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final slotWidth = constraints.maxWidth / items.length;
                return Stack(
                  children: <Widget>[
                    // Sliding Workshop Cobalt active pill
                    AnimatedPositioned(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      left: selectedIndex * slotWidth,
                      top: 0,
                      bottom: 0,
                      width: slotWidth,
                      child: Container(
                        decoration: BoxDecoration(
                          color: t.accent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    Row(
                      children: List<Widget>.generate(items.length, (index) {
                        final item = items[index];
                        final isActive = index == selectedIndex;
                        final fg = isActive
                            ? t.instrumentInkPrimary
                            : t.dockInactive;

                        return Expanded(
                          child: Semantics(
                            selected: isActive,
                            button: true,
                            label: item.label,
                            child: Material(
                              type: MaterialType.transparency,
                              borderRadius: BorderRadius.circular(14),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                splashColor:
                                    t.onAccent.withValues(alpha: 0.12),
                                highlightColor:
                                    t.onAccent.withValues(alpha: 0.06),
                                onTap: () => onTap(index),
                                child: SizedBox(
                                  height: 52,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      Icon(item.icon, size: 19, color: fg),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: isActive
                                            ? text.navLabelActive
                                                .copyWith(color: fg)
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
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
