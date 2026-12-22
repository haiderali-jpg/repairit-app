import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../state/repair_provider.dart';
import '../../state/settings_provider.dart';
import '../theme/app_icons.dart';
import '../widgets/repairit_toast.dart';
import 'codes_tab.dart';
import 'diagnose_tab.dart';
import 'log_tab.dart';
import 'settings_tab.dart';

/// Root 4-tab Material 3 navigation shell featuring a non-overlapping `180ms`
/// directional tab transition (eliminating ghosted cross-fade text) and a
/// locked bottom Material 3 `NavigationBar` (`Diagnose`, `Codes`, `Log`,
/// `Settings`).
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
  late final List<Widget> _tabs;

  @override
  void initState() {
    super.initState();
    _tabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: 1.0,
    );
    _tabs = <Widget>[
      DiagnoseTab(onOpenSettings: () => _selectTab(3)),
      const CodesTab(),
      LogTab(onBrowseGuides: () => _selectTab(0)),
      const SettingsTab(),
    ];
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
    final activeStack = IndexedStack(
      index: _selectedIndex,
      children: _tabs,
    );

    return Scaffold(
      body: AnimatedBuilder(
        animation: _tabController,
        child: activeStack,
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(AppIcons.diagnose),
            selectedIcon: Icon(AppIcons.diagnose),
            label: 'Diagnose',
          ),
          NavigationDestination(
            icon: Icon(AppIcons.codes),
            selectedIcon: Icon(AppIcons.codes),
            label: 'Codes',
          ),
          NavigationDestination(
            icon: Icon(AppIcons.log),
            selectedIcon: Icon(AppIcons.log),
            label: 'Log',
          ),
          NavigationDestination(
            icon: Icon(AppIcons.settings),
            selectedIcon: Icon(AppIcons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
