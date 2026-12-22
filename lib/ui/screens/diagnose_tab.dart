import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../engine/engine.dart';
import '../../state/auth_provider.dart';
import '../../state/repair_provider.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import '../widgets/app_routes.dart';
import '../widgets/appliance_glyph.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/filter_pill.dart';
import '../widgets/interactive_appliance_mascot.dart';
import '../widgets/kinetic_button.dart';
import '../widgets/ledger_card.dart';
import '../widgets/motion_primitives.dart';
import '../widgets/repairit_logo.dart';
import '../widgets/repairit_toast.dart';
import '../widgets/sheet_drag_handle.dart';
import '../widgets/status_badge.dart';
import 'appliance_guides_screen.dart';
import 'auth_screen.dart';
import 'diagnostic_tree_screen.dart';
import 'guide_detail_screen.dart';
import 'photo_triage_screen.dart';

/// Dashboard-first Material 3 `Diagnose` tab featuring:
/// - Calm tonal header (`RepairIt` + `Offline ready` pill)
/// - Interactive broken appliance workshop card (`Scan Broken Item` + search)
/// - Recent Repairs quick-resume cards when history exists
/// - Balanced 2-column appliance launcher grid (`ApplianceSwellRoute`)
/// - Thumb-zone lower-third Scan CTA (`Start photo triage`)
class DiagnoseTab extends StatefulWidget {
  /// Creates the Diagnose tab.
  const DiagnoseTab({
    super.key,
    required this.onOpenSettings,
  });

  /// Navigates to the Settings tab from inline offline/key links.
  final VoidCallback onOpenSettings;

  @override
  State<DiagnoseTab> createState() => _DiagnoseTabState();
}

class _DiagnoseTabState extends State<DiagnoseTab> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openPhotoTriage() {
    Navigator.of(context).push(
      BottomSheetSpringRoute<void>(
        builder: (_) => PhotoTriageScreen(
          onOpenSettings: () {
            Navigator.of(context).pop();
            widget.onOpenSettings();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repair = context.watch<RepairProvider>();
    final t = context.tokens;
    final text = context.appText;
    final recentEntries = repair.logEntries.take(2).toList();

    if (_searchController.text != repair.searchQuery) {
      _searchController.value = TextEditingValue(
        text: repair.searchQuery,
        selection: TextSelection.collapsed(offset: repair.searchQuery.length),
      );
    }

    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: (repair.isLoadingAssets ||
              repair.assetLoadError != null)
          ? null
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: KineticButton(
                label: 'Start photo triage',
                icon: AppIcons.camera,
                fullWidth: false,
                variant: KineticButtonVariant.primary,
                onPressed: _openPhotoTriage,
              ),
            ),
      body: SafeArea(
        bottom: false,
        child: repair.isLoadingAssets
            ? const _LoadingView()
            : repair.assetLoadError != null
                ? Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: EmptyStateCard(
                      icon: AppIcons.danger,
                      title: 'Could not load repair guides',
                      message: repair.assetLoadError!,
                      actionLabel: 'Retry',
                      primaryAction: true,
                      onAction: () => repair.initialize(),
                    ),
                  )
                : ListView(
                    key: const PageStorageKey<String>('diagnose_tab_scroll'),
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      96.0,
                    ),
                    children: <Widget>[
                      const _BrandHeader(),
                      const SizedBox(height: AppSpacing.md),
                      InteractiveApplianceMascot(
                        controller: _searchController,
                        searchQuery: repair.searchQuery,
                        onQueryChanged: repair.setSearchQuery,
                        onClearQuery: () {
                          unawaited(HapticFeedback.selectionClick());
                          _searchController.clear();
                          repair.setSearchQuery('');
                        },
                      ),
                      if (!repair.dismissedSafetyNotice) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        MaskReveal(
                          child: _SafetyNoticeStrip(
                            onDismiss: () {
                              unawaited(HapticFeedback.selectionClick());
                              repair.dismissSafetyNotice();
                            },
                          ),
                        ),
                      ],
                      if (repair.activeDraftGuide != null &&
                          repair.activeDraft != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        _ResumeDraftStrip(
                          guide: repair.activeDraftGuide!,
                          draft: repair.activeDraft!,
                        ),
                      ],
                      if (recentEntries.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          'Recent repairs',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.sectionHeading,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Column(
                          children: List<Widget>.generate(
                            recentEntries.length,
                            (index) {
                              final entry = recentEntries[index];
                              final guide = repair.guideById(entry.guideId);
                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: index == recentEntries.length - 1
                                      ? 0
                                      : AppSpacing.sm,
                                ),
                                child: _RecentRepairTile(
                                  entry: entry,
                                  guide: guide,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'Pick an appliance',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.sectionHeading,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: ApplianceKind.featured.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: AppSpacing.md,
                          mainAxisSpacing: AppSpacing.md,
                          mainAxisExtent: 128,
                        ),
                        itemBuilder: (context, index) {
                          final appliance = ApplianceKind.featured[index];
                          final count = repair.guides
                              .where(appliance.matchesGuide)
                              .length;
                          return StaggeredListItem(
                            index: index,
                            child: _ApplianceLauncherTile(
                              appliance: appliance,
                              guideCount: count,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'Difficulty',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.sectionHeading,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: <Widget>[
                          FilterPill(
                            label: 'All skills',
                            selected: repair.selectedSkillTag == null,
                            onTap: () => repair.setSkillTagFilter(null),
                          ),
                          for (final tag in SkillTag.values)
                            FilterPill(
                              label: tag.label,
                              selected: repair.selectedSkillTag == tag,
                              onTap: () => repair.setSkillTagFilter(
                                repair.selectedSkillTag == tag ? null : tag,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              repair.selectedCategory ?? 'Repair guides',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.sectionHeading,
                            ),
                          ),
                          if (repair.selectedCategory != null)
                            TextButton(
                              onPressed: () {
                                unawaited(HapticFeedback.selectionClick());
                                repair.setCategoryFilter(null);
                              },
                              child: const Text('Show all'),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm + 2,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: t.surfaceRecessed,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${repair.filteredGuides.length}',
                              style: text.monoCaptionBold.copyWith(
                                color: t.inkSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (repair.filteredGuides.isEmpty)
                        EmptyStateCard(
                          icon: AppIcons.search,
                          title: 'No matching guides found',
                          message:
                              'Try another English or Roman Urdu keyword, or clear active filters.',
                          actionLabel: 'Clear filters',
                          onAction: () {
                            _searchController.clear();
                            repair.clearDiagnoseFilters();
                          },
                        )
                      else
                        LedgerCard(
                          padding: EdgeInsets.zero,
                          elevated: true,
                          child: Column(
                            children: List<Widget>.generate(
                              repair.filteredGuides.length,
                              (index) {
                                final guide = repair.filteredGuides[index];
                                return StaggeredListItem(
                                  index: index,
                                  child: Column(
                                    children: <Widget>[
                                      if (index > 0)
                                        Divider(
                                          height: 1.0,
                                          indent: 72,
                                          color: t.hairline,
                                        ),
                                      _GuideManualRow(guide: guide),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final t = context.tokens;
    final text = context.appText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        const RepairItLogo(size: 36),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'RepairIt',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.screenTitle.copyWith(fontSize: 22),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: t.safe,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Offline ready',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelBold.copyWith(
                        fontSize: 11,
                        color: t.safe,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 122,
            minHeight: AppSpacing.minTapTarget,
          ),
          child: Align(
            alignment: Alignment.centerRight,
            widthFactor: 1.0,
            child: Material(
              color: user != null ? t.accentWash : t.surface,
              shape: StadiumBorder(
                side: BorderSide(
                  color: user != null ? t.accentBorder : t.hairline,
                  width: 1.0,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  unawaited(HapticFeedback.selectionClick());
                  if (user != null) {
                    unawaited(_showAccountSheet(context, user));
                  } else {
                    Navigator.of(context).push(
                      SlideLeftRoute<void>(
                        builder: (_) => const AuthScreen(),
                      ),
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: user != null ? t.accent : t.surfaceRecessed,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: user != null
                              ? Text(
                                  user.initials,
                                  style: text.labelBold.copyWith(
                                    fontSize: 10.5,
                                    color: t.onAccent,
                                  ),
                                )
                              : Icon(
                                  AppIcons.user,
                                  size: 14,
                                  color: t.inkSecondary,
                                ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          user != null ? user.firstName : 'Sign in',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelBold.copyWith(
                            fontSize: 11.5,
                            color: user != null ? t.onAccentWash : t.inkPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showAccountSheet(BuildContext context, AuthUser user) async {
    final shouldSignOut = await showRepairItBottomSheet<bool>(
      context: context,
      builder: (sheetContext) {
        final t = sheetContext.tokens;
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const SheetDragHandle(),
                Row(
                  children: <Widget>[
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: t.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          user.initials,
                          style: text.labelBold.copyWith(color: t.onAccent),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            user.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.sectionHeading,
                          ),
                          Text(
                            user.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.label,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerLeft,
                  child: StatusBadge.source(user.method.label),
                ),
                const SizedBox(height: AppSpacing.lg),
                KineticButton(
                  label: 'Sign out',
                  icon: AppIcons.logOut,
                  variant: KineticButtonVariant.surface,
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (shouldSignOut == true && context.mounted) {
      await context.read<AuthProvider>().signOut();
      if (!context.mounted) return;
      showRepairItToast(
        context,
        'Signed out.',
        icon: AppIcons.check,
      );
    }
  }
}

class _RecentRepairTile extends StatelessWidget {
  const _RecentRepairTile({
    required this.entry,
    required this.guide,
  });

  final RepairLogEntry entry;
  final RepairGuide? guide;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  entry.guideTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyCompactBold.copyWith(color: t.inkPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.category} · ${entry.status.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.label.copyWith(color: t.inkSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          StatusBadge.logStatus(entry.status),
        ],
      ),
    );

    if (guide == null) {
      return LedgerCard(
        padding: EdgeInsets.zero,
        tonal: true,
        borderRadius: 18.0,
        child: content,
      );
    }

    return LedgerCard(
      padding: EdgeInsets.zero,
      tonal: true,
      borderRadius: 18.0,
      child: InkWell(
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          Navigator.of(context).push(
            SlideLeftRoute<void>(
              builder: (_) => GuideDetailScreen(
                guide: guide!,
                existingEntry: entry,
              ),
            ),
          );
        },
        child: content,
      ),
    );
  }
}

class _ApplianceLauncherTile extends StatelessWidget {
  const _ApplianceLauncherTile({
    required this.appliance,
    required this.guideCount,
  });

  final ApplianceKind appliance;
  final int guideCount;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    return ApplianceSwellTile(
      appliance: appliance,
      originColor: t.surface,
      originRadius: t.radiusCard,
      destinationBuilder: (_) => ApplianceGuidesScreen(appliance: appliance),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: t.accentWash,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Center(
                    child: ApplianceGlyph(
                      kind: appliance,
                      size: 25,
                      color: t.onAccentWash,
                      accentColor: t.accent,
                      strokeWidth: 2.2,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: t.surfaceRecessed,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$guideCount',
                    style: text.monoCaption.copyWith(
                      fontSize: 11,
                      color: t.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  appliance.shortLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.cardTitle.copyWith(color: t.inkPrimary),
                ),
                Text(
                  appliance.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.label.copyWith(fontSize: 12, color: t.inkMuted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SafetyNoticeStrip extends StatelessWidget {
  const _SafetyNoticeStrip({required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    return LedgerCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      tonal: true,
      borderRadius: 16.0,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 12, left: 4),
            child: Icon(
              AppIcons.shieldAlert,
              size: 18,
              color: t.accent,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Safety first',
                    style: text.labelBold.copyWith(color: t.inkPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Cut 220V breakers before checking wiring. For gas leaks, smoke, or sparks call 1122 or 1199.',
                    style: text.label.copyWith(color: t.inkSecondary),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTapTarget,
              minHeight: AppSpacing.minTapTarget,
            ),
            tooltip: 'Dismiss safety notice',
            onPressed: onDismiss,
            icon: Icon(
              AppIcons.close,
              size: 18,
              color: t.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResumeDraftStrip extends StatelessWidget {
  const _ResumeDraftStrip({
    required this.guide,
    required this.draft,
  });

  final RepairGuide guide;
  final DiagnosticDraft draft;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    return LedgerCard(
      padding: EdgeInsets.zero,
      color: t.accentWash,
      borderRadius: 18.0,
      child: InkWell(
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          Navigator.of(context).push(
            SlideLeftRoute<void>(
              builder: (_) => DiagnosticTreeScreen(
                guide: guide,
                initialDraft: draft,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Icon(AppIcons.clock, size: 18, color: t.accent),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Pick up where you left off',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelBold.copyWith(
                        fontSize: 12,
                        color: t.onAccentWash,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      guide.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyCompactBold.copyWith(
                        color: t.onAccentWash,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(AppIcons.chevronRight, size: 18, color: t.onAccentWash),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideManualRow extends StatelessWidget {
  const _GuideManualRow({required this.guide});

  final RepairGuide guide;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final appliance = ApplianceKind.fromGuide(guide);
    final costLabel = CostSafetyEvaluator.formatPkrRange(
      guide.diyCostPkrMin,
      guide.diyCostPkrMax,
    );

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        splashColor: t.accent.withValues(alpha: 0.08),
        highlightColor: t.accent.withValues(alpha: 0.04),
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          Navigator.of(context).push(
            SlideLeftRoute<void>(
              builder: (_) => DiagnosticTreeScreen(guide: guide),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 14,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: t.accentWash,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Center(
                  child: ApplianceGlyph(
                    kind: appliance,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      guide.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.cardTitle,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${guide.skillTag.label} · ${guide.estimatedMinutes} min · $costLabel',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.label.copyWith(color: t.inkSecondary),
                    ),
                    const SizedBox(height: 6),
                    StatusBadge.safety(guide.safetyLevel),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.only(top: 10),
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
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: LedgerCard(
          elevated: true,
          child: Row(
            children: <Widget>[
              Icon(AppIcons.clock, size: AppIcons.size, color: t.accent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Loading repair guides...',
                  style: context.appText.bodyCompact,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
