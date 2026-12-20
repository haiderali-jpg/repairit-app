import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/repair_provider.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import '../widgets/appliance_glyph.dart';
import '../widgets/appliance_morph_route.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/ledger_card.dart';
import '../widgets/status_badge.dart';
import 'diagnostic_tree_screen.dart';

/// Destination screen reached from the Home interactive appliance launcher via
/// the 3-stage [ApplianceMorphRoute].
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
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: <Widget>[
            // High-contrast Carbon Black hero plaque for the chosen appliance
            LedgerCard(
              darkInstrument: true,
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: t.accent,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Center(
                      child: ApplianceGlyph(
                        kind: appliance,
                        size: 38,
                        color: t.onAccent,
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
                          '${guides.length} OFFLINE ${guides.length == 1 ? 'MANUAL' : 'MANUALS'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.eyebrow.copyWith(color: t.accent),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appliance.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.screenTitle.copyWith(
                            color: t.instrumentInkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appliance.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyCompact.copyWith(
                            color: t.instrumentInkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('AVAILABLE DIAGNOSTICS', style: text.eyebrow),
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
              Column(
                children: List<Widget>.generate(guides.length, (index) {
                  final guide = guides[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == guides.length - 1 ? 0 : AppSpacing.md,
                    ),
                    child: ApplianceMorphTile(
                      appliance: ApplianceKind.fromGuide(guide),
                      originColor: t.surface,
                      originRadius: t.radiusCard,
                      originLabel: guide.title,
                      show3DLip: true,
                      pressedColor: t.surfaceRecessed,
                      lipColor: const Color(0xFFC5CCD6),
                      borderColor: t.hairline,
                      borderWidth: 1.5,
                      destinationBuilder: (_) =>
                          DiagnosticTreeScreen(guide: guide),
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
                                    style: text.cardTitle,
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: <Widget>[
                                      StatusBadge.skill(guide.skillTag),
                                      StatusBadge.safety(guide.safetyLevel),
                                      StatusBadge.spec(
                                        '${guide.estimatedMinutes} min',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: t.inkPrimary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Icon(
                                  AppIcons.chevronRight,
                                  size: 16,
                                  color: t.onAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
          ],
        ),
      ),
    );
  }
}
