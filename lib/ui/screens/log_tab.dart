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
import '../widgets/thumbnail_box.dart';
import 'diagnostic_tree_screen.dart';
import 'guide_detail_screen.dart';

/// Repair history ledger tab displaying PKR saved, bookmarks, and Undo deletes.
class LogTab extends StatelessWidget {
  /// Creates the Log tab.
  const LogTab({
    super.key,
    required this.onBrowseGuides,
  });

  /// Switches back to the Diagnose tab from empty states.
  final VoidCallback onBrowseGuides;

  void _openBookmark(BuildContext context, RepairGuide guide) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DiagnosticTreeScreen(guide: guide),
      ),
    );
  }

  void _openLogEntry(
    BuildContext context,
    RepairProvider repair,
    RepairLogEntry entry,
  ) {
    final guide = repair.guideById(entry.guideId);
    if (guide == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GuideDetailScreen(
          guide: guide,
          existingEntry: entry,
        ),
      ),
    );
  }

  Future<void> _deleteWithUndo(
    BuildContext context,
    RepairProvider repair,
    RepairLogEntry entry,
  ) async {
    final removed = await repair.deleteLogEntryForUndo(entry.id);
    if (removed == null || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final controller = messenger.showSnackBar(
      SnackBar(
        content: Text('Removed "${removed.guideTitle}".'),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            repair.undoLastDelete();
          },
        ),
      ),
    );

    final reason = await controller.closed;
    if (reason != SnackBarClosedReason.action) {
      await repair.finalizePendingDelete(entryId: removed.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repair = context.watch<RepairProvider>();
    final text = context.appText;
    final savings = repair.savingsSummary;
    final bookmarks = repair.bookmarkedGuides;
    final entries = repair.filteredLogEntries;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Repair log'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          LedgerCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Estimated PKR saved',
                  style: text.labelBold.copyWith(
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  CostSafetyEvaluator.formatPkr(savings.totalSavedPkr),
                  style: text.metricDisplay,
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _LedgerCount(
                        label: 'Fixed DIY',
                        count: savings.fixedDiyCount,
                        color: AppColors.positive,
                      ),
                    ),
                    Expanded(
                      child: _LedgerCount(
                        label: 'Called tech',
                        count: savings.calledTechCount,
                        color: AppColors.caution,
                      ),
                    ),
                    Expanded(
                      child: _LedgerCount(
                        label: 'In progress',
                        count: savings.inProgressCount,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Bookmarks', style: text.sectionHeading),
          const SizedBox(height: AppSpacing.sm),
          if (bookmarks.isEmpty)
            EmptyStateCard(
              icon: AppIcons.bookmark,
              title: 'No bookmarked guides',
              message: 'Save any repair guide from its top bar for quick access.',
              actionLabel: 'Browse guides',
              onAction: onBrowseGuides,
            )
          else
            LedgerCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: List<Widget>.generate(bookmarks.length, (index) {
                  final guide = bookmarks[index];
                  return Column(
                    children: <Widget>[
                      if (index > 0) const Divider(height: 1),
                      InkWell(
                        onTap: () => _openBookmark(context, guide),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                AppIcons.bookmarkActive,
                                size: AppIcons.size,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  guide.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodyCompactBold,
                                ),
                              ),
                              const Icon(
                                AppIcons.chevronRight,
                                size: AppIcons.size,
                                color: AppColors.inkMuted,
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
          const SizedBox(height: AppSpacing.xl),
          Text('Repair history', style: text.sectionHeading),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              _LogFilterChip(
                label: 'All',
                selected: repair.logStatusFilter == null,
                onTap: () => repair.setLogStatusFilter(null),
              ),
              for (final status in RepairLogStatus.values)
                _LogFilterChip(
                  label: status.label,
                  selected: repair.logStatusFilter == status,
                  onTap: () => repair.setLogStatusFilter(
                    repair.logStatusFilter == status ? null : status,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (entries.isEmpty)
            EmptyStateCard(
              icon: AppIcons.log,
              title: repair.logEntries.isEmpty
                  ? 'No repairs logged yet'
                  : 'No entries for this status',
              message: repair.logEntries.isEmpty
                  ? 'Complete or save a guide checklist to track fixes and estimated PKR saved.'
                  : 'Choose another status filter to view saved repairs.',
              actionLabel:
                  repair.logEntries.isEmpty ? 'Browse guides' : 'Show all',
              onAction: repair.logEntries.isEmpty
                  ? onBrowseGuides
                  : () => repair.setLogStatusFilter(null),
            )
          else
            LedgerCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: List<Widget>.generate(entries.length, (index) {
                  final entry = entries[index];
                  final guide = repair.guideById(entry.guideId);
                  final totalSteps = guide?.repairSteps.length ?? 0;

                  return Column(
                    children: <Widget>[
                      if (index > 0) const Divider(height: 1),
                      InkWell(
                        onTap: () => _openLogEntry(context, repair, entry),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              ThumbnailBox(path: entry.thumbnailPath),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      entry.guideTitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.bodyCompactBold,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Wrap(
                                      spacing: AppSpacing.sm,
                                      runSpacing: AppSpacing.xs,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: <Widget>[
                                        StatusBadge.logStatus(entry.status),
                                        if (totalSteps > 0)
                                          Text(
                                            '${entry.tickedSteps.length}/$totalSteps steps',
                                            style: text.monoCaption,
                                          ),
                                      ],
                                    ),
                                    if (entry.notes.trim().isNotEmpty) ...<Widget>[
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        entry.notes,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.label,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: AppSpacing.minTapTarget,
                                  minHeight: AppSpacing.minTapTarget,
                                ),
                                tooltip: 'Delete entry',
                                onPressed: () =>
                                    _deleteWithUndo(context, repair, entry),
                                icon: const Icon(
                                  AppIcons.delete,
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

class _LedgerCount extends StatelessWidget {
  const _LedgerCount({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = context.appText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '$count',
          style: text.monoDataBold.copyWith(color: color),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.label,
        ),
      ],
    );
  }
}

class _LogFilterChip extends StatelessWidget {
  const _LogFilterChip({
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
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: selected
                  ? text.bodyCompactBold.copyWith(color: AppColors.accentInk)
                  : text.bodyCompact.copyWith(color: AppColors.inkPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
