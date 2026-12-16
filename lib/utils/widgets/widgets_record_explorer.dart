import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/record_categories.dart';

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
    required this.totals,
    this.currency,
  });

  final TextEditingController searchController;
  final bool points;
  final String? category, currency;
  final bool? direction;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onCategorySelected;
  final ValueChanged<bool?> onDirectionSelected;
  final LedgerExplorerTotals? totals;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return WidgetsRecordExplorer(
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
      metrics: buildLedgerExplorerMetrics(
        context,
        points: points,
        totals: totals,
        currency: currency,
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
      color: Colors.green,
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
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
                  prefixIcon: const Icon(Icons.search),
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
        child: TextButton(onPressed: onRetry, child: Text(retryLabel)),
      );
    }
    return empty ? Center(child: Text(emptyLabel)) : const SizedBox.shrink();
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
