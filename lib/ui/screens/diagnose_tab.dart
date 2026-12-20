import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../engine/engine.dart';
import '../../state/repair_provider.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/filter_pill.dart';
import '../widgets/ledger_card.dart';
import '../widgets/status_badge.dart';
import '../widgets/tactile_pressable.dart';
import 'diagnostic_tree_screen.dart';
import 'photo_triage_screen.dart';

/// Primary Home / Triage tab anchored by a focal Instrument Dark lookup hero,
/// compact inline safety strip, tactile filter pills, and hairline manual rows.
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
  static const List<String> _categories = <String>[
    'Cooling & AC',
    'Electrical & UPS',
    'Internet & Routers',
    'Plumbing & Water',
    'Fans & Lighting',
    'Kitchen & Geyser',
    'Washing Machines',
    'Dispensers & Stabilizers',
  ];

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

  void _openGuide(RepairGuide guide, {DiagnosticDraft? draft}) {
    Navigator.of(context).push(
      AppTheme.route<void>(
        (_) => DiagnosticTreeScreen(guide: guide, initialDraft: draft),
      ),
    );
  }

  void _openPhotoTriage() {
    HapticFeedback.lightImpact();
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
                      _EditorialHeader(guideCount: repair.guides.length),
                      const SizedBox(height: AppSpacing.lg),
                      _InstrumentHeroCard(
                        controller: _searchController,
                        searchQuery: repair.searchQuery,
                        onQueryChanged: repair.setSearchQuery,
                        onClearQuery: () {
                          HapticFeedback.selectionClick();
                          _searchController.clear();
                          repair.setSearchQuery('');
                        },
                        onStartPhotoTriage: _openPhotoTriage,
                      ),
                      if (!repair.dismissedSafetyNotice) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        _SafetyNoticeStrip(
                          onDismiss: () {
                            HapticFeedback.selectionClick();
                            repair.dismissSafetyNotice();
                          },
                        ),
                      ],
                      if (repair.activeDraftGuide != null &&
                          repair.activeDraft != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        _ResumeDraftStrip(
                          guide: repair.activeDraftGuide!,
                          onResume: () => _openGuide(
                            repair.activeDraftGuide!,
                            draft: repair.activeDraft,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'CATEGORIES',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.eyebrow,
                            ),
                          ),
                          if (repair.selectedCategory != null)
                            TextButton(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                repair.setCategoryFilter(null);
                              },
                              child: const Text('Show all'),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: _categories.map((category) {
                          final count = repair.guides
                              .where((g) => g.category == category)
                              .length;
                          final selected = repair.selectedCategory == category;
                          return FilterPill(
                            label: category,
                            icon: AppIcons.forCategory(category),
                            trailingCount: count,
                            selected: selected,
                            onTap: () => repair.setCategoryFilter(
                              selected ? null : category,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'DIFFICULTY',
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
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: t.surfaceRecessed,
                              borderRadius: BorderRadius.circular(8),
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
                                final showVoltage = _mains220VCategories
                                    .contains(guide.category);
                                return Column(
                                  children: <Widget>[
                                    if (index > 0) const Divider(height: 1),
                                    _GuideManualRow(
                                      guide: guide,
                                      showVoltageSpec: showVoltage,
                                      onTap: () => _openGuide(guide),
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

class _EditorialHeader extends StatelessWidget {
  const _EditorialHeader({required this.guideCount});

  final int guideCount;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: t.accentWash,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: t.accentBorder, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: t.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'OFFLINE READY',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.eyebrow.copyWith(color: t.accent),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '220V · $guideCount MANUALS',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.eyebrow,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('RepairIt', style: text.screenDisplay),
      ],
    );
  }
}

class _InstrumentHeroCard extends StatelessWidget {
  const _InstrumentHeroCard({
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
    final controlRadius = BorderRadius.circular(t.radiusControl);

    return LedgerCard(
      darkInstrument: true,
      elevated: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'FIELD TRIAGE',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.eyebrow.copyWith(color: t.instrumentInkMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Look up a fault or inspect by photo',
            style: text.sectionHeading.copyWith(color: t.instrumentInkPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: controller,
            onChanged: onQueryChanged,
            textInputAction: TextInputAction.search,
            cursorColor: t.instrumentInkPrimary,
            style: text.body.copyWith(color: t.instrumentInkPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: t.instrumentWell,
              hintText: 'Search symptom (e.g., pankha, bijli, AC)',
              hintStyle: text.bodyCompact.copyWith(color: t.instrumentInkMuted),
              prefixIcon: Icon(
                AppIcons.search,
                size: AppIcons.size,
                color: t.instrumentInkMuted,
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
                borderSide: BorderSide(color: t.instrumentBorder, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: controlRadius,
                borderSide: BorderSide(color: t.instrumentBorder, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: controlRadius,
                borderSide: BorderSide(
                  color: t.accentWash.withValues(alpha: 0.65),
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TactilePressable(
            borderRadius: BorderRadius.circular(t.radiusButton),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onStartPhotoTriage,
                icon: const Icon(AppIcons.camera, size: AppIcons.size),
                label: const Text(
                  'Start photo triage',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ],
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
      color: t.cautionWash,
      borderColor: t.cautionBorder,
      borderRadius: t.radiusButton,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Icon(
              AppIcons.shieldAlert,
              size: 18,
              color: t.caution,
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
                    style: text.labelBold.copyWith(color: t.caution),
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
              color: t.inkSecondary,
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
    required this.onResume,
  });

  final RepairGuide guide;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final radius = BorderRadius.circular(t.radiusButton);

    return TactilePressable(
      onTap: onResume,
      borderRadius: radius,
      haptic: TactileHaptic.selection,
      child: LedgerCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        color: t.accentWash,
        borderColor: t.accentBorder,
        borderRadius: t.radiusButton,
        child: Row(
          children: <Widget>[
            Icon(
              AppIcons.clock,
              size: AppIcons.size,
              color: t.accent,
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
            Icon(
              AppIcons.chevronRight,
              size: AppIcons.size,
              color: t.accent,
            ),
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
    required this.onTap,
  });

  final RepairGuide guide;
  final bool showVoltageSpec;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final costLabel = CostSafetyEvaluator.formatPkrRange(
      guide.diyCostPkrMin,
      guide.diyCostPkrMax,
    );

    return TactilePressable(
      onTap: onTap,
      borderRadius: BorderRadius.zero,
      haptic: TactileHaptic.selection,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: t.surfaceRecessed,
                borderRadius: BorderRadius.circular(t.radiusControl),
                border: Border.all(color: t.hairline, width: 1),
              ),
              child: Center(
                child: Icon(
                  AppIcons.forCategory(guide.category),
                  size: 18,
                  color: t.inkPrimary,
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
                    style: text.monoCaption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Icon(
                AppIcons.chevronRight,
                size: 18,
                color: t.inkMuted,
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
          child: Row(
            children: <Widget>[
              Icon(AppIcons.clock, size: AppIcons.size, color: t.inkMuted),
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
