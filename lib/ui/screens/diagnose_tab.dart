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
import '../widgets/appliance_glyph.dart';
import '../widgets/appliance_morph_route.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/filter_pill.dart';
import '../widgets/kinetic_button.dart';
import '../widgets/ledger_card.dart';
import '../widgets/status_badge.dart';
import 'appliance_guides_screen.dart';
import 'diagnostic_tree_screen.dart';
import 'photo_triage_screen.dart';

/// Bold Electric Orange + Carbon Black Home / Triage tab featuring:
/// - High-contrast Carbon Black command hero with Electric Orange primary CTA
/// - 2-column Interactive Appliance Launcher Grid (morphing 3-stage transitions)
/// - Crisp inline safety notice strip & draft resume shortcut
/// - Skill filters and punchy manual rows launching via [ApplianceMorphRoute]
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
  static const Set<String> _mains220VCategories = <String>{
    'Cooling & AC',
    'Electrical & UPS',
    'Fans & Lighting',
    'Kitchen & Geyser',
    'Washing Machines',
    'Dispensers & Stabilizers',
  };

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
      AppTheme.route<void>(
        (_) => PhotoTriageScreen(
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
                      _BrandHeader(guideCount: repair.guides.length),
                      const SizedBox(height: AppSpacing.md),
                      _CarbonCommandHero(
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
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'APPLIANCES',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.eyebrow,
                            ),
                          ),
                          Text(
                            'TAP TO INSPECT',
                            style: text.eyebrow.copyWith(color: t.accent),
                          ),
                        ],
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
                          mainAxisExtent: 112,
                        ),
                        itemBuilder: (context, index) {
                          final appliance = ApplianceKind.featured[index];
                          final count = repair.guides
                              .where(appliance.matchesGuide)
                              .length;
                          return _ApplianceLauncherTile(
                            appliance: appliance,
                            guideCount: count,
                            isAccentFeatured: index == 0,
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'SKILL LEVEL',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.eyebrow,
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
                              color: t.inkPrimary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${repair.filteredGuides.length}',
                              style: text.monoCaptionBold.copyWith(
                                color: t.instrumentInkPrimary,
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
                                final showVoltage = _mains220VCategories
                                    .contains(guide.category);
                                return Column(
                                  children: <Widget>[
                                    if (index > 0) const Divider(height: 1.5),
                                    _GuideManualRow(
                                      guide: guide,
                                      showVoltageSpec: showVoltage,
                                    ),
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
  const _BrandHeader({required this.guideCount});

  final int guideCount;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '220V · $guideCount MANUALS',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.eyebrow,
              ),
              const SizedBox(height: 2),
              Text('RepairIt', style: text.screenDisplay),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: t.inkPrimary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: t.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'OFFLINE READY',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.eyebrow.copyWith(
                  fontSize: 10,
                  color: t.instrumentInkPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CarbonCommandHero extends StatelessWidget {
  const _CarbonCommandHero({
    required this.controller,
    required this.searchQuery,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.onStartPhotoTriage,
  });

  final TextEditingController controller;
  final String searchQuery;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;
  final VoidCallback onStartPhotoTriage;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final controlRadius = BorderRadius.circular(t.radiusButton);

    return LedgerCard(
      darkInstrument: true,
      elevated: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'COMMAND DECK',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.eyebrow.copyWith(color: t.accent),
                ),
              ),
              Container(
                width: 28,
                height: 4,
                decoration: BoxDecoration(
                  color: t.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Spot the fault. Fix it safely.',
            style: text.screenTitle.copyWith(
              color: t.instrumentInkPrimary,
              fontSize: 21,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: controller,
            onChanged: onQueryChanged,
            textInputAction: TextInputAction.search,
            cursorColor: t.accent,
            style: text.body.copyWith(color: t.instrumentInkPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: t.instrumentWell,
              hintText: 'Search symptom (e.g., pankha, bijli, AC)',
              hintStyle: text.bodyCompact.copyWith(color: t.instrumentInkMuted),
              prefixIcon: Icon(
                AppIcons.search,
                size: AppIcons.size,
                color: t.accent,
              ),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      constraints: const BoxConstraints(
                        minWidth: AppSpacing.minTapTarget,
                        minHeight: AppSpacing.minTapTarget,
                      ),
                      tooltip: 'Clear search',
                      onPressed: onClearQuery,
                      icon: Icon(
                        AppIcons.close,
                        size: AppIcons.size,
                        color: t.instrumentInkMuted,
                      ),
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: controlRadius,
                borderSide: BorderSide(color: t.instrumentBorder, width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: controlRadius,
                borderSide: BorderSide(color: t.instrumentBorder, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: controlRadius,
                borderSide: BorderSide(color: t.accent, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          KineticButton(
            label: 'Start photo triage',
            icon: AppIcons.camera,
            variant: KineticButtonVariant.orange,
            onPressed: onStartPhotoTriage,
          ),
        ],
      ),
    );
  }
}

class _ApplianceLauncherTile extends StatelessWidget {
  const _ApplianceLauncherTile({
    required this.appliance,
    required this.guideCount,
    required this.isAccentFeatured,
  });

  final ApplianceKind appliance;
  final int guideCount;
  final bool isAccentFeatured;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final bg = isAccentFeatured ? t.accent : t.surface;
    final fg = isAccentFeatured ? t.onAccent : t.inkPrimary;
    final sub = isAccentFeatured
        ? t.onAccent.withValues(alpha: 0.85)
        : t.inkMuted;
    final border = isAccentFeatured ? t.accentEdge : t.hairline;

    return ApplianceMorphTile(
      appliance: appliance,
      originColor: bg,
      originRadius: t.radiusCard,
      destinationBuilder: (_) => ApplianceGuidesScreen(appliance: appliance),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(t.radiusCard),
          border: Border.all(color: border, width: 1.5),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: isAccentFeatured
                  ? t.accentEdge
                  : t.ambientShadowColor,
              blurRadius: 0,
              offset: const Offset(0, 3),
            ),
          ],
        ),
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
                    color: isAccentFeatured
                        ? t.inkPrimary
                        : t.canvas,
                    borderRadius: BorderRadius.circular(11),
                    border: isAccentFeatured
                        ? null
                        : Border.all(color: t.hairline, width: 1),
                  ),
                  child: Center(
                    child: ApplianceGlyph(
                      kind: appliance,
                      size: 26,
                      color: isAccentFeatured ? t.onAccent : t.inkPrimary,
                      accentColor: isAccentFeatured ? t.accent : t.accent,
                      strokeWidth: 2.3,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isAccentFeatured
                        ? t.onAccent.withValues(alpha: 0.22)
                        : t.inkPrimary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$guideCount',
                    style: text.monoCaptionBold.copyWith(
                      fontSize: 11,
                      color: t.onAccent,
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
                  style: text.cardTitle.copyWith(color: fg),
                ),
                Text(
                  appliance.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.label.copyWith(fontSize: 11, color: sub),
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
      color: t.accentWash,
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
              color: t.accentPressed,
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
                    style: text.label.copyWith(color: t.inkPrimary),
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
              color: t.inkPrimary,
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

    return ApplianceMorphTile(
      appliance: ApplianceKind.fromGuide(guide),
      originColor: t.surface,
      originRadius: t.radiusButton,
      destinationBuilder: (_) =>
          DiagnosticTreeScreen(guide: guide, initialDraft: draft),
      child: LedgerCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        selected: true,
        elevated: true,
        borderRadius: t.radiusButton,
        child: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: t.accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Icon(AppIcons.clock, size: 18, color: t.onAccent),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'RESUME CHECK',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.eyebrow.copyWith(color: t.accent),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    guide.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyCompactBold,
                  ),
                ],
              ),
            ),
            Icon(AppIcons.chevronRight, size: 20, color: t.inkPrimary),
          ],
        ),
      ),
    );
  }
}

class _GuideManualRow extends StatelessWidget {
  const _GuideManualRow({
    required this.guide,
    required this.showVoltageSpec,
  });

  final RepairGuide guide;
  final bool showVoltageSpec;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final appliance = ApplianceKind.fromGuide(guide);
    final costLabel = CostSafetyEvaluator.formatPkrRange(
      guide.diyCostPkrMin,
      guide.diyCostPkrMax,
    );

    return ApplianceMorphTile(
      appliance: appliance,
      originColor: t.surface,
      originRadius: 0,
      borderRadius: BorderRadius.zero,
      enablePressScale: false,
      destinationBuilder: (_) => DiagnosticTreeScreen(guide: guide),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: t.canvas,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: t.hairline, width: 1.5),
              ),
              child: Center(
                child: ApplianceGlyph(
                  kind: appliance,
                  size: 24,
                  color: t.inkPrimary,
                  accentColor: t.accent,
                  strokeWidth: 2.3,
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
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      StatusBadge.skill(guide.skillTag),
                      StatusBadge.safety(guide.safetyLevel),
                      StatusBadge.spec('${guide.estimatedMinutes} min'),
                      if (showVoltageSpec) StatusBadge.spec('220V'),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'DIY $costLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.monoCaptionBold.copyWith(color: t.inkSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Icon(
                AppIcons.chevronRight,
                size: 18,
                color: t.inkPrimary,
              ),
            ),
          ],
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
