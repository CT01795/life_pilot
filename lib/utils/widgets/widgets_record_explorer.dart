import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Shared ledger presentation; querying and paging stay with the caller.
class WidgetsLedgerRecordFilters extends StatelessWidget {
  const WidgetsLedgerRecordFilters({
    super.key,
    required this.searchController,
    required this.points,
    required this.category,
    required this.direction,
    required this.onSearchChanged,
    required this.onCategorySelected,
    required this.onDirectionSelected,
    required this.fromDay,
    required this.throughDay,
    required this.onDatesSelected,
    required this.onClearAll,
    this.captureScope,
  });

  final TextEditingController searchController;
  final bool points;
  final String? category;
  final bool? direction;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onCategorySelected;
  final ValueChanged<bool?> onDirectionSelected;
  final DateTime? fromDay, throughDay;
  final void Function(DateTime?, DateTime?) onDatesSelected;
  final VoidCallback onClearAll;
  final RouteViewScope Function()? captureScope;

  Future<void> _pickDates(BuildContext context) async {
    final scope = captureScope?.call() ?? WidgetsRouteScope.maybeOf(context);
    if (scope?.isCurrent() == false) return;
    final now = DateTime.now();
    final selection = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year + 100, 12, 31),
      initialDateRange: fromDay == null || throughDay == null
          ? null
          : DateTimeRange(start: fromDay!, end: throughDay!),
      builder: (context, child) => scope == null
          ? child!
          : WidgetsRouteScope(
              changes: scope.changes,
              isCurrent: scope.isCurrent,
              child: child!,
            ),
    );
    if (context.mounted && scope?.isCurrent() != false && selection != null) {
      onDatesSelected(selection.start, selection.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    final dates = MaterialLocalizations.of(context);
    final dateLabel = [
      fromDay,
      throughDay,
    ].whereType<DateTime>().map(dates.formatCompactDate).join(' – ');
    void clearKeyword() {
      searchController.clear();
      onSearchChanged('');
    }

    final fields = WidgetsRecordExplorer(
      searchController: searchController,
      searchHint: loc.recordSearchHint,
      clearTooltip: loc.clear,
      categories: [
        RecordCategoryFilterOption(value: null, label: loc.recordAllCategories),
        for (final key
            in points ? RecordCategories.points : RecordCategories.accounting)
          RecordCategoryFilterOption(
            value: key,
            label: RecordCategories.label(loc, key),
          ),
      ],
      selectedCategory: category,
      selectedDirection: direction,
      positiveLabel: points ? loc.eventPointIncrease : loc.eventIncome,
      negativeLabel: points ? loc.eventPointDecrease : loc.eventExpense,
      onSearchChanged: onSearchChanged,
      onCategorySelected: onCategorySelected,
      onDirectionSelected: onDirectionSelected,
      metrics: const [],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Material(
        color: notebookPaper(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: chrome.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: ValueListenableBuilder(
          valueListenable: searchController,
          builder: (context, value, _) {
            final keyword = value.text.trim();
            final chips = <(String, VoidCallback)>[
              if (dateLabel.isNotEmpty)
                (dateLabel, () => onDatesSelected(null, null)),
              if (keyword.isNotEmpty) (keyword, clearKeyword),
              if (category case final key?)
                (
                  RecordCategories.label(loc, key),
                  () => onCategorySelected(null),
                ),
              if (direction case final positive?)
                (
                  positive
                      ? (points ? loc.eventPointIncrease : loc.eventIncome)
                      : (points ? loc.eventPointDecrease : loc.eventExpense),
                  () => onDirectionSelected(null),
                ),
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExpansionTile(
                  key: PageStorageKey(searchController),
                  maintainState: true,
                  shape: const Border(),
                  collapsedShape: const Border(),
                  leading: Icon(Icons.tune_rounded, color: chrome.selectedInk),
                  title: Text(loc.ledgerCurrentFilters),
                  subtitle: dateLabel.isEmpty ? Text(loc.ledgerAllDates) : null,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDates(context),
                          icon: const Icon(Icons.date_range_outlined),
                          label: Text(loc.ledgerFilterDates),
                        ),
                      ),
                    ),
                    fields,
                  ],
                ),
                if (chips.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final (label, remove) in chips)
                          InputChip(
                            label: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            backgroundColor: chrome.selected,
                            labelStyle: TextStyle(color: chrome.selectedInk),
                            deleteIconColor: chrome.selectedInk,
                            deleteButtonTooltipMessage: '${loc.clear}: $label',
                            onDeleted: remove,
                          ),
                        TextButton(
                          onPressed: () {
                            searchController.clear();
                            onClearAll();
                          },
                          child: Text(loc.ledgerClearFilters),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class RecordCategoryFilterOption {
  const RecordCategoryFilterOption({required this.value, required this.label});

  final String? value;
  final String label;
}

class RecordExplorerMetric {
  const RecordExplorerMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
}

/// Presents the full-filter totals supplied by the Controller, without
/// depending on how many rows are visible or where they were loaded.
List<RecordExplorerMetric> buildLedgerExplorerMetrics(
  BuildContext context, {
  required bool points,
  required LedgerExplorerTotals? totals,
  String? currency,
}) {
  if (totals == null) return const [];
  final loc = AppLocalizations.of(context)!;
  final colors = Theme.of(context).colorScheme;
  final formatter = NumberFormat(
    points ? '#,##0' : '#,##0.####',
    loc.localeName,
  );
  final unit = points ? loc.pointsUnit : currency?.trim();
  String valueWithUnit(num value) => [
    formatter.format(value),
    if (unit != null && unit.isNotEmpty) unit,
  ].join(' ');
  final net = totals.positive + totals.negative;
  return [
    RecordExplorerMetric(
      icon: points ? Icons.add_circle_outline : Icons.south_west,
      label: points ? loc.eventPointIncrease : loc.eventIncome,
      value: valueWithUnit(totals.positive),
      color: colors.primary,
    ),
    RecordExplorerMetric(
      icon: points ? Icons.remove_circle_outline : Icons.north_east,
      label: points ? loc.eventPointDecrease : loc.eventExpense,
      value: valueWithUnit(totals.negative.abs()),
      color: colors.error,
    ),
    RecordExplorerMetric(
      icon: Icons.swap_vert,
      label: loc.recordNetChange,
      value: valueWithUnit(net),
      color: net < 0 ? colors.error : colors.primary,
    ),
  ];
}

class WidgetsRecordExplorer extends StatefulWidget {
  const WidgetsRecordExplorer({
    super.key,
    required this.searchController,
    required this.searchHint,
    required this.clearTooltip,
    required this.categories,
    required this.selectedCategory,
    required this.onSearchChanged,
    required this.onCategorySelected,
    required this.metrics,
    this.selectedDirection,
    this.onDirectionSelected,
    this.positiveLabel,
    this.negativeLabel,
  });

  final TextEditingController searchController;
  final String searchHint;
  final String clearTooltip;
  final List<RecordCategoryFilterOption> categories;
  final String? selectedCategory;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onCategorySelected;
  final List<RecordExplorerMetric> metrics;
  final bool? selectedDirection;
  final ValueChanged<bool?>? onDirectionSelected;
  final String? positiveLabel, negativeLabel;

  @override
  State<WidgetsRecordExplorer> createState() => _WidgetsRecordExplorerState();
}

class _WidgetsRecordExplorerState extends State<WidgetsRecordExplorer> {
  final ScrollController _categoryScrollController = ScrollController();
  final ScrollController _metricScrollController = ScrollController();

  @override
  void dispose() {
    _categoryScrollController.dispose();
    _metricScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = DashboardNotebookTone.honey.accent(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: notebookPaper(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: widget.searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: widget.searchHint,
                  prefixIcon: Icon(Icons.search, color: accent),
                  suffixIcon: widget.searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: widget.clearTooltip,
                          onPressed: () {
                            widget.searchController.clear();
                            widget.onSearchChanged('');
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ),
                onChanged: widget.onSearchChanged,
              ),
              Gaps.h8,
              _RecordHorizontalLane(
                controller: _categoryScrollController,
                child: Row(
                  children: [
                    for (final category in widget.categories) ...[
                      FilterChip(
                        selected: widget.selectedCategory == category.value,
                        label: Text(category.label),
                        onSelected: (_) =>
                            widget.onCategorySelected(category.value),
                      ),
                      Gaps.w8,
                    ],
                  ],
                ),
              ),
              if (widget.onDirectionSelected != null)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final positive in [true, false])
                      FilterChip(
                        label: Text(
                          (positive
                              ? widget.positiveLabel
                              : widget.negativeLabel)!,
                        ),
                        selected: widget.selectedDirection == positive,
                        onSelected: (selected) => widget.onDirectionSelected!(
                          selected ? positive : null,
                        ),
                      ),
                  ],
                ),
              if (widget.metrics.isNotEmpty) Gaps.h8,
              if (widget.metrics.isNotEmpty)
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 420) {
                      return _RecordHorizontalLane(
                        controller: _metricScrollController,
                        child: Row(
                          children: [
                            for (
                              var index = 0;
                              index < widget.metrics.length;
                              index++
                            ) ...[
                              if (index > 0) Gaps.w8,
                              SizedBox(
                                width: 128,
                                child: _RecordMetricTile(
                                  metric: widget.metrics[index],
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }
                    final width = (constraints.maxWidth - 16) / 3;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (
                          var index = 0;
                          index < widget.metrics.length;
                          index++
                        ) ...[
                          if (index > 0) Gaps.w8,
                          SizedBox(
                            width: width,
                            child: _RecordMetricTile(
                              metric: widget.metrics[index],
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class WidgetsLedgerPeriodSummary extends StatelessWidget {
  const WidgetsLedgerPeriodSummary({
    super.key,
    required this.points,
    required this.totals,
    this.currency,
  });

  final bool points;
  final LedgerExplorerTotals? totals;
  final String? currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = DashboardNotebookTone.honey.accent(context);
    final loc = AppLocalizations.of(context)!;
    final metrics = buildLedgerExplorerMetrics(
      context,
      points: points,
      totals: totals,
      currency: currency,
    );
    if (metrics.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                loc.ledgerSummaryTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(loc.ledgerSummaryScope, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                for (final metric in metrics)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(metric.label, style: theme.textTheme.labelMedium),
                      Text(
                        metric.value,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: metric.color == Colors.green
                              ? DashboardNotebookTone.sage.accent(context)
                              : metric.color,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class WidgetsLedgerResultStatus extends StatelessWidget {
  const WidgetsLedgerResultStatus({
    super.key,
    required this.loading,
    required this.failed,
    required this.empty,
    required this.retryLabel,
    required this.emptyLabel,
    required this.onRetry,
  });

  final bool loading, failed, empty;
  final String retryLabel, emptyLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (loading) return const LinearProgressIndicator();
    if (failed) {
      return Center(
        child: Column(
          children: [
            Text(
              AppLocalizations.of(context)!.dashboardLoadFailed,
              textAlign: TextAlign.center,
            ),
            TextButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
      );
    }
    return empty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    color: DashboardNotebookTone.honey.accent(context),
                  ),
                  Gaps.h8,
                  Text(emptyLabel, textAlign: TextAlign.center),
                ],
              ),
            ),
          )
        : const SizedBox.shrink();
  }
}

/// Keep a single scrollbar OUTSIDE the text viewport, after every label/value.
/// Desktop's automatic scrollbar is disabled only for this explicit lane.
class _RecordHorizontalLane extends StatelessWidget {
  const _RecordHorizontalLane({required this.controller, required this.child});

  final ScrollController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.removePadding(
    context: context,
    // This lane is inside the page, not at the physical screen edge. The
    // scrollbar's inherited bottom safe area would move its thumb over text.
    removeBottom: true,
    child: Scrollbar(
      controller: controller,
      thumbVisibility: true,
      thickness: 4,
      scrollbarOrientation: ScrollbarOrientation.bottom,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScrollConfiguration(
            behavior: ScrollConfiguration.of(
              context,
            ).copyWith(scrollbars: false),
            child: SingleChildScrollView(
              controller: controller,
              scrollDirection: Axis.horizontal,
              child: child,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    ),
  );
}

class _RecordMetricTile extends StatelessWidget {
  const _RecordMetricTile({required this.metric});

  final RecordExplorerMetric metric;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${metric.label}: ${metric.value}',
      child: Column(
        children: [
          Icon(metric.icon, size: 20, color: metric.color),
          Gaps.h4,
          Text(
            metric.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium,
          ),
          Gaps.h4,
          Text(
            metric.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: metric.color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
