import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../engine/engine.dart';
import '../../state/repair_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/ledger_card.dart';
import '../widgets/status_badge.dart';
import 'diagnostic_tree_screen.dart';
import 'photo_triage_screen.dart';

/// Primary landing tab: safety notice, draft resume, photo triage CTA,
/// English + Roman Urdu search, skill filters, 6-category grid, and guides.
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
      MaterialPageRoute<void>(
        builder: (_) => DiagnosticTreeScreen(guide: guide, initialDraft: draft),
      ),
    );
  }

  void _openPhotoTriage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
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
    final text = context.appText;

    if (_searchController.text != repair.searchQuery) {
      _searchController.value = TextEditingValue(
        text: repair.searchQuery,
        selection: TextSelection.collapsed(offset: repair.searchQuery.length),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('RepairIt'),
      ),
      body: repair.isLoadingAssets
          ? const _LoadingView()
          : repair.assetLoadError != null
              ? Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: EmptyStateCard(
                    icon: AppIcons.danger,
                    title: 'Could not load repair guides',
                    message: repair.assetLoadError!,
                    actionLabel: 'Retry',
                    onAction: () => repair.initialize(),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: <Widget>[
                    if (!repair.dismissedSafetyNotice) ...<Widget>[
                      _SafetyNoticeBanner(
                        onDismiss: () => repair.dismissSafetyNotice(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (repair.activeDraftGuide != null &&
                        repair.activeDraft != null) ...<Widget>[
                      _ResumeDraftBanner(
                        guide: repair.activeDraftGuide!,
                        onResume: () => _openGuide(
                          repair.activeDraftGuide!,
                          draft: repair.activeDraft,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _openPhotoTriage,
                        icon: const Icon(AppIcons.camera, size: AppIcons.size),
                        label: const Text(
                          'Start photo triage',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    TextField(
                      controller: _searchController,
                      onChanged: repair.setSearchQuery,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Search symptom (e.g., pankha, bijli, AC)',
                        prefixIcon: const Icon(
                          AppIcons.search,
                          size: AppIcons.size,
                          color: AppColors.inkMuted,
                        ),
                        suffixIcon: repair.searchQuery.isNotEmpty
                            ? IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: AppSpacing.minTapTarget,
                                  minHeight: AppSpacing.minTapTarget,
                                ),
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  repair.setSearchQuery('');
                                },
                                icon: const Icon(
                                  AppIcons.close,
                                  size: AppIcons.size,
                                  color: AppColors.inkMuted,
                                ),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        _SelectableChip(
                          label: 'All skills',
                          selected: repair.selectedSkillTag == null,
                          onTap: () => repair.setSkillTagFilter(null),
                        ),
                        for (final tag in SkillTag.values)
                          _SelectableChip(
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
                          child: Text('Categories', style: text.sectionHeading),
                        ),
                        if (repair.selectedCategory != null)
                          TextButton(
                            onPressed: () => repair.setCategoryFilter(null),
                            child: const Text('Show all'),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _categories.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: AppSpacing.md,
                        mainAxisSpacing: AppSpacing.md,
                        mainAxisExtent: 120,
                      ),
                      itemBuilder: (context, index) {
                        final category = _categories[index];
                        final count = repair.guides
                            .where((g) => g.category == category)
                            .length;
                        final selected = repair.selectedCategory == category;

                        return InkWell(
                          borderRadius: BorderRadius.circular(AppRadii.container),
                          onTap: () => repair.setCategoryFilter(
                            selected ? null : category,
                          ),
                          child: LedgerCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            color: selected
                                ? AppColors.positiveTint
                                : AppColors.surface,
                            borderColor:
                                selected ? AppColors.accent : AppColors.divider,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Icon(
                                  AppIcons.forCategory(category),
                                  size: AppIcons.size,
                                  color: selected
                                      ? AppColors.accent
                                      : AppColors.inkPrimary,
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      category,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.bodyCompactBold.copyWith(
                                        color: selected
                                            ? AppColors.accent
                                            : AppColors.inkPrimary,
                                      ),
                                    ),
                                    Text(
                                      '$count guides',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.monoCaption,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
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
                        Text(
                          '${repair.filteredGuides.length}',
                          style: text.monoCaptionBold,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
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
                        child: Column(
                          children: List<Widget>.generate(
                            repair.filteredGuides.length,
                            (index) {
                              final guide = repair.filteredGuides[index];
                              return Column(
                                children: <Widget>[
                                  if (index > 0) const Divider(height: 1),
                                  _GuideLedgerRow(
                                    guide: guide,
                                    onTap: () => _openGuide(guide),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: LedgerCard(
          child: Row(
            children: <Widget>[
              const Icon(
                AppIcons.clock,
                size: AppIcons.size,
                color: AppColors.inkMuted,
              ),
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

class _SafetyNoticeBanner extends StatelessWidget {
  const _SafetyNoticeBanner({required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final text = context.appText;

    return LedgerCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      color: AppColors.cautionTint,
      borderColor: AppColors.caution,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xs),
            child: Icon(
              AppIcons.shieldCheck,
              size: AppIcons.size,
              color: AppColors.caution,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Safety first',
                  style: text.bodyCompactBold.copyWith(color: AppColors.caution),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Switch off breakers before checking wiring. Stop for gas leaks, smoke, or sparks and call 1122 or 1199.',
                  style: text.bodyCompact.copyWith(color: AppColors.inkPrimary),
                ),
              ],
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTapTarget,
              minHeight: AppSpacing.minTapTarget,
            ),
            tooltip: 'Dismiss safety notice',
            onPressed: onDismiss,
            icon: const Icon(
              AppIcons.close,
              size: AppIcons.size,
              color: AppColors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResumeDraftBanner extends StatelessWidget {
  const _ResumeDraftBanner({
    required this.guide,
    required this.onResume,
  });

  final RepairGuide guide;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final text = context.appText;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.container),
      onTap: onResume,
      child: LedgerCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        color: AppColors.positiveTint,
        borderColor: AppColors.positive,
        child: Row(
          children: <Widget>[
            const Icon(
              AppIcons.clock,
              size: AppIcons.size,
              color: AppColors.positive,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Resume check',
                    style: text.labelBold.copyWith(color: AppColors.positive),
                  ),
                  Text(
                    guide.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyCompactBold,
                  ),
                ],
              ),
            ),
            const Icon(
              AppIcons.chevronRight,
              size: AppIcons.size,
              color: AppColors.positive,
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectableChip extends StatelessWidget {
  const _SelectableChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = context.appText;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.control),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.borderInteractive,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: selected
                    ? text.bodyCompactBold.copyWith(color: AppColors.accentInk)
                    : text.bodyCompact.copyWith(color: AppColors.inkPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideLedgerRow extends StatelessWidget {
  const _GuideLedgerRow({
    required this.guide,
    required this.onTap,
  });

  final RepairGuide guide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = context.appText;
    final costLabel = CostSafetyEvaluator.formatPkrRange(
      guide.diyCostPkrMin,
      guide.diyCostPkrMax,
    );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    guide.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.sectionHeading,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      StatusBadge.skill(guide.skillTag),
                      StatusBadge.safety(guide.safetyLevel),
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
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.xs),
              child: Icon(
                AppIcons.chevronRight,
                size: AppIcons.size,
                color: AppColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
