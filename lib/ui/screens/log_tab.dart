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
import '../widgets/repairit_toast.dart';
import '../widgets/status_badge.dart';
import '../widgets/thumbnail_box.dart';
import 'diagnostic_tree_screen.dart';
import 'guide_detail_screen.dart';

/// Calm repair history log showing estimated PKR saved on a soft Midnight Slate
/// summary card, pinned bookmarks, and chronological repair entries pushing via
/// [SlideLeftRoute].
class LogTab extends StatelessWidget {
  /// Creates the Log tab.
  const LogTab({
    super.key,
    required this.onBrowseGuides,
  });

  /// Switches back to the Diagnose tab from empty states.
  final VoidCallback onBrowseGuides;

  Future<void> _deleteWithUndo(
    BuildContext context,
    RepairProvider repair,
    RepairLogEntry entry,
  ) async {
    unawaited(HapticFeedback.lightImpact());
    final removed = await repair.deleteLogEntryForUndo(entry.id);
    if (removed == null || !context.mounted) return;

    final controller = showRepairItToast(
      context,
      'Removed "${removed.guideTitle}".',
      duration: const Duration(seconds: 4),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () {
          unawaited(repair.undoLastDelete());
        },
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
    final t = context.tokens;
    final text = context.appText;
    final savings = repair.savingsSummary;
    final bookmarks = repair.bookmarkedGuides;
    final entries = repair.filteredLogEntries;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          key: const PageStorageKey<String>('log_tab_scroll'),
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
            Text('Repair log', style: text.screenDisplay),
            const SizedBox(height: AppSpacing.md),
            // Soft Midnight Slate PKR savings summary card
            LedgerCard(
              darkInstrument: true,
              elevated: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Estimated PKR saved',
                    style: text.labelBold.copyWith(
                      color: const Color(0xFF93C5FD),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    CostSafetyEvaluator.formatPkr(savings.totalSavedPkr),
                    style: text.metricDisplay.copyWith(
                      color: t.instrumentInkPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      color: t.instrumentWell,
                      borderRadius: BorderRadius.circular(t.radiusControl),
                      border: Border.all(
                        color: t.instrumentBorder,
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _LedgerMetric(
                            label: 'Fixed DIY',
                            count: savings.fixedDiyCount,
                            color: const Color(0xFF93C5FD),
                          ),
                        ),
                        Container(
                          width: 1.0,
                          height: 30,
                          color: t.instrumentBorder,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _LedgerMetric(
                            label: 'Called tech',
                            count: savings.calledTechCount,
                            color: t.instrumentInkPrimary,
                          ),
                        ),
                        Container(
                          width: 1.0,
                          height: 30,
                          color: t.instrumentBorder,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _LedgerMetric(
                            label: 'In progress',
                            count: savings.inProgressCount,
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
            Row(
              children: <Widget>[
                Expanded(
                  child: Text('Bookmarks', style: text.sectionHeading),
                ),
                Text(
                  '${bookmarks.length}',
                  style: text.monoCaptionBold.copyWith(color: t.inkMuted),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (bookmarks.isEmpty)
              LedgerCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: t.accentWash,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Center(
                        child: Icon(
                          AppIcons.bookmark,
                          size: 18,
                          color: t.onAccentWash,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'No bookmarked guides',
                            style: text.bodyCompactBold,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Pin a manual from its top bar for quick offline recall.',
                            style: text.label,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              LedgerCard(
                padding: EdgeInsets.zero,
                elevated: true,
                child: Column(
                  children: List<Widget>.generate(bookmarks.length, (index) {
                    final guide = bookmarks[index];
                    return Column(
                      children: <Widget>[
                        if (index > 0) const Divider(height: 1.0),
                        Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            splashColor: t.accent.withValues(alpha: 0.08),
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
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    AppIcons.bookmarkActive,
                                    size: AppIcons.size,
                                    color: t.accent,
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
                                  Icon(
                                    AppIcons.chevronRight,
                                    size: 18,
                                    color: t.inkMuted,
                                  ),
                                ],
                              ),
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
                FilterPill(
                  label: 'All',
                  selected: repair.logStatusFilter == null,
                  onTap: () => repair.setLogStatusFilter(null),
                ),
                for (final status in RepairLogStatus.values)
                  FilterPill(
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
                    ? 'Save a completed checklist or technician quote to track your household repairs.'
                    : 'Switch the filter above to view other logged repairs.',
                actionLabel:
                    repair.logEntries.isEmpty ? 'Browse guides' : 'Show all',
                primaryAction: repair.logEntries.isEmpty,
                onAction: repair.logEntries.isEmpty
                    ? onBrowseGuides
                    : () => repair.setLogStatusFilter(null),
              )
            else
              Column(
                children: List<Widget>.generate(entries.length, (index) {
                  final entry = entries[index];
                  final guide = repair.guideById(entry.guideId);
                  final totalSteps = guide?.repairSteps.length ?? 0;

                  return StaggeredListItem(
                    index: index,
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: index == entries.length - 1 ? 0 : AppSpacing.md,
                      ),
                      child: _LedgerEntryCard(
                        entry: entry,
                        guide: guide,
                        totalSteps: totalSteps,
                        onDelete: () => _deleteWithUndo(context, repair, entry),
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

class _LedgerEntryCard extends StatelessWidget {
  const _LedgerEntryCard({
    required this.entry,
    required this.guide,
    required this.totalSteps,
    required this.onDelete,
  });

  final RepairLogEntry entry;
  final RepairGuide? guide;
  final int totalSteps;
  final VoidCallback onDelete;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    final cardContent = Padding(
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
                  style: text.cardTitle,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    StatusBadge.logStatus(entry.status),
                    Text(
                      totalSteps > 0
                          ? '${entry.tickedSteps.length}/$totalSteps steps · ${_formatDate(entry.savedAt)}'
                          : _formatDate(entry.savedAt),
                      style: text.label.copyWith(color: t.inkMuted),
                    ),
                  ],
                ),
                if (entry.notes.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    entry.notes,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyCompact,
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
            onPressed: onDelete,
            icon: Icon(
              AppIcons.delete,
              size: 18,
              color: t.inkMuted,
            ),
          ),
        ],
      ),
    );

    final linkedGuide = guide;
    if (linkedGuide == null) {
      return LedgerCard(
        padding: EdgeInsets.zero,
        elevated: true,
        child: cardContent,
      );
    }

    return LedgerCard(
      padding: EdgeInsets.zero,
      elevated: true,
      child: InkWell(
        splashColor: t.accent.withValues(alpha: 0.08),
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          Navigator.of(context).push(
            SlideLeftRoute<void>(
              builder: (_) => GuideDetailScreen(
                guide: linkedGuide,
                existingEntry: entry,
              ),
            ),
          );
        },
        child: cardContent,
      ),
    );
  }
}

class _LedgerMetric extends StatelessWidget {
  const _LedgerMetric({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '$count',
          style: text.monoDataBold.copyWith(fontSize: 17, color: color),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.label.copyWith(color: t.instrumentInkMuted),
        ),
      ],
    );
  }
}
