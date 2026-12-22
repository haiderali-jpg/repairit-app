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
import '../widgets/ledger_card.dart';
import '../widgets/motion_primitives.dart';
import '../widgets/status_badge.dart';
import 'diagnostic_tree_screen.dart';

/// Calm category guide directory reached from Home appliance tiles via
/// [ApplianceSwellRoute]. Selecting a guide pushes [DiagnosticTreeScreen]
/// with [SlideLeftRoute].
class ApplianceGuidesScreen extends StatelessWidget {
  /// Creates a filtered manual directory for [appliance].
  const ApplianceGuidesScreen({
    super.key,
    required this.appliance,
  });

  /// Selected appliance silhouette and filter group.
  final ApplianceKind appliance;

  @override
  Widget build(BuildContext context) {
    final repair = context.watch<RepairProvider>();
    final t = context.tokens;
    final text = context.appText;
    final guides = repair.guides.where(appliance.matchesGuide).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTapTarget,
            minHeight: AppSpacing.minTapTarget,
          ),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(AppIcons.back, size: AppIcons.size),
        ),
        title: Text(appliance.title),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          key: PageStorageKey<String>('appliance_guides_${appliance.name}'),
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: <Widget>[
            // Soft tonal workshop category header card
            LedgerCard(
              color: t.accentWash,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: t.surface,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Center(
                      child: ApplianceGlyph(
                        kind: appliance,
                        size: 34,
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
                          '${guides.length} offline ${guides.length == 1 ? 'guide' : 'guides'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelBold.copyWith(
                            color: t.onAccentWash,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appliance.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.screenTitle.copyWith(
                            color: t.onAccentWash,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appliance.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyCompact.copyWith(
                            color: t.onAccentWash.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Troubleshooting guides', style: text.sectionHeading),
            const SizedBox(height: AppSpacing.md),
            if (guides.isEmpty)
              EmptyStateCard(
                icon: AppIcons.search,
                title: 'No guides available',
                message: 'Return to Diagnose to browse all offline manuals.',
                actionLabel: 'Back',
                onAction: () => Navigator.of(context).pop(),
              )
            else
              LedgerCard(
                padding: EdgeInsets.zero,
                elevated: true,
                child: Column(
                  children: List<Widget>.generate(guides.length, (index) {
                    final guide = guides[index];
                    final costLabel = CostSafetyEvaluator.formatPkrRange(
                      guide.diyCostPkrMin,
                      guide.diyCostPkrMax,
                    );
                    return StaggeredListItem(
                      index: index,
                      child: Column(
                        children: <Widget>[
                          if (index > 0) const Divider(height: 1.0),
                          Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              splashColor: t.accent.withValues(alpha: 0.08),
                              highlightColor: t.accent.withValues(alpha: 0.04),
                              onTap: () {
                                unawaited(HapticFeedback.selectionClick());
                                Navigator.of(context).push(
                                  SlideLeftRoute<void>(
                                    builder: (_) =>
                                        DiagnosticTreeScreen(guide: guide),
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
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                                            style: text.label.copyWith(
                                              color: t.inkSecondary,
                                            ),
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
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
