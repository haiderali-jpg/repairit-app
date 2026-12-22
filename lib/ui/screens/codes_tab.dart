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
import '../widgets/empty_state_card.dart';
import '../widgets/filter_pill.dart';
import '../widgets/ledger_card.dart';
import '../widgets/motion_primitives.dart';
import '../widgets/status_badge.dart';
import 'diagnostic_tree_screen.dart';

/// Calm offline brand & error-code directory with `JetBrainsMono` tabular code
/// plaques and crisp [SlideLeftRoute] transitions into diagnostic trees.
class CodesTab extends StatefulWidget {
  /// Creates the Codes tab.
  const CodesTab({super.key});

  @override
  State<CodesTab> createState() => _CodesTabState();
}

class _CodesTabState extends State<CodesTab> {
  static const ErrorCodeMatcher _matcher = ErrorCodeMatcher();

  late final TextEditingController _queryController;
  String _query = '';
  String _selectedBrand = 'All';

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController();
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    unawaited(HapticFeedback.selectionClick());
    _queryController.clear();
    setState(() {
      _query = '';
      _selectedBrand = 'All';
    });
  }

  @override
  Widget build(BuildContext context) {
    final repair = context.watch<RepairProvider>();
    final t = context.tokens;
    final text = context.appText;

    final brands = <String>[
      'All',
      ...<String>{for (final c in repair.errorCodes) c.brand},
    ];

    final matches = _matcher.search(
      _query,
      repair.errorCodes,
      brandFilter: _selectedBrand == 'All' ? null : _selectedBrand,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          key: const PageStorageKey<String>('codes_tab_scroll'),
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: <Widget>[
            Text('Error codes', style: text.screenDisplay),
            const SizedBox(height: 2),
            Text(
              '${repair.errorCodes.length} offline brand codes',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyCompact,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _queryController,
              onChanged: (value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              style: text.monoDataBold.copyWith(color: t.inkPrimary),
              decoration: InputDecoration(
                hintText: 'Enter code or LED (e.g., e-06, E01, RED LOS)',
                prefixIcon: Icon(
                  AppIcons.search,
                  size: AppIcons.size,
                  color: t.accent,
                ),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        constraints: const BoxConstraints(
                          minWidth: AppSpacing.minTapTarget,
                          minHeight: AppSpacing.minTapTarget,
                        ),
                        tooltip: 'Clear code search',
                        onPressed: () {
                          unawaited(HapticFeedback.selectionClick());
                          _queryController.clear();
                          setState(() => _query = '');
                        },
                        icon: Icon(
                          AppIcons.close,
                          size: AppIcons.size,
                          color: t.inkMuted,
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Filter by brand',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.labelBold.copyWith(color: t.inkSecondary),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: brands.map((brand) {
                return FilterPill(
                  label: brand,
                  selected: _selectedBrand == brand,
                  onTap: () => setState(() => _selectedBrand = brand),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text('Matches', style: text.sectionHeading),
                ),
                const SizedBox(width: AppSpacing.sm),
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
                    '${matches.length}',
                    style: text.monoCaptionBold.copyWith(
                      color: t.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (matches.isEmpty)
              EmptyStateCard(
                icon: AppIcons.codes,
                title: 'No matching error codes',
                message:
                    'Try removing hyphens or spaces, or clear the brand filter.',
                actionLabel: 'Clear filters',
                onAction: _clearFilters,
              )
            else
              LedgerCard(
                padding: EdgeInsets.zero,
                elevated: true,
                child: Column(
                  children: List<Widget>.generate(matches.length, (index) {
                    final code = matches[index].errorCode;
                    final guide = repair.guideById(code.linkedGuideId);
                    return StaggeredListItem(
                      index: index,
                      child: Column(
                        children: <Widget>[
                          if (index > 0) const Divider(height: 1.0),
                          _CodeDirectoryRow(code: code, linkedGuide: guide),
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

class _CodeDirectoryRow extends StatelessWidget {
  const _CodeDirectoryRow({
    required this.code,
    required this.linkedGuide,
  });

  final ApplianceErrorCode code;
  final RepairGuide? linkedGuide;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    final rowContent = Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    StatusBadge.code(code.code, severity: code.severity),
                    StatusBadge.safety(code.severity),
                    Text(
                      '${code.brand} · ${code.applianceType}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.label.copyWith(color: t.inkSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  code.meaning,
                  style: text.body.copyWith(color: t.inkPrimary),
                ),
                if (code.isModelDependent) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    'Typical meaning — confirm against unit label',
                    style: text.label.copyWith(color: t.accent),
                  ),
                ],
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
    );

    final guide = linkedGuide;
    if (guide == null) return rowContent;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        splashColor: t.accent.withValues(alpha: 0.08),
        highlightColor: t.accent.withValues(alpha: 0.04),
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          Navigator.of(context).push(
            SlideLeftRoute<void>(
              builder: (_) => DiagnosticTreeScreen(
                guide: guide,
                errorCodeLabel: '${code.brand} ${code.code}',
              ),
            ),
          );
        },
        child: rowContent,
      ),
    );
  }
}
