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

/// Instant offline brand and normalized error-code lookup tab.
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
    _queryController.clear();
    setState(() {
      _query = '';
      _selectedBrand = 'All';
    });
  }

  void _openLinkedGuide(RepairProvider repair, ApplianceErrorCode code) {
    final guide = repair.guideById(code.linkedGuideId);
    if (guide == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DiagnosticTreeScreen(
          guide: guide,
          errorCodeLabel: '${code.brand} ${code.code}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repair = context.watch<RepairProvider>();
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
      appBar: AppBar(
        title: const Text('Error codes'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          TextField(
            controller: _queryController,
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Enter code or LED (e.g., e-06, E01, RED LOS)',
              prefixIcon: const Icon(
                AppIcons.search,
                size: AppIcons.size,
                color: AppColors.inkMuted,
              ),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      constraints: const BoxConstraints(
                        minWidth: AppSpacing.minTapTarget,
                        minHeight: AppSpacing.minTapTarget,
                      ),
                      tooltip: 'Clear code search',
                      onPressed: () {
                        _queryController.clear();
                        setState(() => _query = '');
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
            children: brands.map((brand) {
              final selected = _selectedBrand == brand;
              return InkWell(
                borderRadius: BorderRadius.circular(AppRadii.control),
                onTap: () => setState(() => _selectedBrand = brand),
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.minTapTarget,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.accent : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    border: Border.all(
                      color: selected
                          ? AppColors.accent
                          : AppColors.borderInteractive,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        brand,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: selected
                            ? text.bodyCompactBold
                                .copyWith(color: AppColors.accentInk)
                            : text.bodyCompact
                                .copyWith(color: AppColors.inkPrimary),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: <Widget>[
              Expanded(
                child: Text('Matches', style: text.sectionHeading),
              ),
              Text('${matches.length}', style: text.monoCaptionBold),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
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
              child: Column(
                children: List<Widget>.generate(matches.length, (index) {
                  final match = matches[index];
                  final code = match.errorCode;

                  return Column(
                    children: <Widget>[
                      if (index > 0) const Divider(height: 1),
                      InkWell(
                        onTap: () => _openLinkedGuide(repair, code),
                        child: Padding(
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
                                      runSpacing: AppSpacing.xs,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: <Widget>[
                                        StatusBadge.code(
                                          code.code,
                                          severity: code.severity,
                                        ),
                                        StatusBadge.safety(code.severity),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      '${code.brand} - ${code.applianceType}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.labelBold.copyWith(
                                        color: AppColors.inkSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      code.meaning,
                                      style: text.body,
                                    ),
                                    if (code.isModelDependent) ...<Widget>[
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        'Typical meaning — check unit manual',
                                        style: text.label.copyWith(
                                          color: AppColors.caution,
                                        ),
                                      ),
                                    ],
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
                      ),
                    ],
                  );
                }),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
