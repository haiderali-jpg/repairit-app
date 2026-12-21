import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../engine/engine.dart';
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
import '../widgets/ledger_card.dart';
import '../widgets/status_badge.dart';
import 'appliance_guides_screen.dart';
import 'diagnostic_tree_screen.dart';
import 'photo_triage_screen.dart';

/// Warm, calm Home / Diagnose tab featuring:
/// - Clean human header (`RepairIt` + gentle `Offline ready` pill)
/// - Interactive broken appliance workshop cartoon card with search & triage CTA
/// - Balanced 2-column Appliance Grid (all 6 resting cards equal, zero stuck blue)
///   launching categories via [ApplianceSwellRoute]
/// - De-cluttered repair manual rows pushing via [SlideLeftRoute]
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

    if (_searchController.text != repair.searchQuery) {
      _searchController.value = TextEditingValue(
        text: repair.searchQuery,
        selection: TextSelection.collapsed(offset: repair.searchQuery.length),
      );
    }

    return Scaffold(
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
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.xl,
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
                        onStartPhotoTriage: _openPhotoTriage,
                      ),
                      if (!repair.dismissedSafetyNotice) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        _SafetyNoticeStrip(
                          onDismiss: () {
                            unawaited(HapticFeedback.selectionClick());
                            repair.dismissSafetyNotice();
                          },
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
                          mainAxisExtent: 118,
                        ),
                        itemBuilder: (context, index) {
                          final appliance = ApplianceKind.featured[index];
                          final count = repair.guides
                              .where(appliance.matchesGuide)
                              .length;
                          return _ApplianceLauncherTile(
                            appliance: appliance,
                            guideCount: count,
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
                              horizontal: AppSpacing.sm,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: t.surfaceRecessed,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: t.hairline,
                                width: 1.0,
                              ),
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
                                return Column(
                                  children: <Widget>[
                                    if (index > 0) const Divider(height: 1.0),
                                    _GuideManualRow(guide: guide),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.sm),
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
    final t = context.tokens;
    final text = context.appText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Text('RepairIt', style: text.screenDisplay),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: t.safeWash,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: t.safeBorder, width: 1.0),
          ),
          child: Row(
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
              const SizedBox(width: 6),
              Text(
                'Offline ready',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelBold.copyWith(
                  fontSize: 11.5,
                  color: t.safe,
                ),
              ),
            ],
          ),
        ),
      ],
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
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: t.accentWash,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: t.accentBorder, width: 1.0),
                  ),
                  child: Center(
                    child: ApplianceGlyph(
                      kind: appliance,
                      size: 25,
                      color: t.inkPrimary,
                      accentColor: t.accent,
                      strokeWidth: 2.2,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: t.surfaceRecessed,
                    borderRadius: BorderRadius.circular(7),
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
                  style: text.label.copyWith(fontSize: 11.5, color: t.inkMuted),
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
      color: t.surface,
      borderColor: t.accentBorder,
      borderRadius: t.radiusButton,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Icon(
              AppIcons.shieldAlert,
              size: 18,
              color: t.accent,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Safety first',
                    style: text.labelBold.copyWith(color: t.accentPressed),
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
      borderColor: t.accentBorder,
      elevated: true,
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
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: t.accentWash,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: t.accentBorder, width: 1.0),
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
                        fontSize: 11.5,
                        color: t.accentPressed,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      guide.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyCompactBold,
                    ),
                  ],
                ),
              ),
              Icon(AppIcons.chevronRight, size: 18, color: t.inkMuted),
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
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: t.accentWash,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: t.accentBorder, width: 1.0),
                ),
                child: Center(
                  child: ApplianceGlyph(
                    kind: appliance,
                    size: 24,
                    color: t.inkPrimary,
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
