import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/controller_record_statistics.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/service_record_statistics.dart';
import 'package:life_pilot/record_statistics/service_offline_record_statistics.dart';
import 'package:life_pilot/record_statistics/record_statistics_formats.dart';
import 'package:life_pilot/record_statistics/record_statistics_presentation.dart';
import 'package:life_pilot/record_statistics/widgets_record_statistics_notebook.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class PageRecordStatistics extends StatefulWidget {
  final String accountId;
  final String accountName;
  final RecordStatisticsKind kind;
  final String? currency;
  final ServiceRecordStatistics? service;
  final ServiceOfflineRecordStatistics? offline;
  const PageRecordStatistics({
    super.key,
    required this.accountId,
    required this.accountName,
    required this.kind,
    this.currency,
    this.service,
    this.offline,
  });
  @override
  State<PageRecordStatistics> createState() => _PageRecordStatisticsState();
}

class _PageRecordStatisticsState extends State<PageRecordStatistics> {
  late final ControllerRecordStatistics controller;
  late final bool Function() _isCurrent;
  final _scroll = ScrollController();
  bool _cumulative = true;
  DateTime? _selectedMonth;
  RecordStatisticsPresentation? _presentation;
  @override
  void initState() {
    super.initState();
    controller = ControllerRecordStatistics(
      auth: widget.offline == null ? context.read<ControllerAuth>() : null,
      offline: widget.offline,
      accountId: widget.accountId,
      kind: widget.kind,
      currency: widget.currency,
      history: true,
      service: widget.service,
    );
    _isCurrent = controller.captureViewScope();
    unawaited(controller.load());
  }

  @override
  void dispose() {
    controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => WidgetsRouteScope(
    changes: controller,
    isCurrent: _isCurrent,
    child: _buildPage(context),
  );

  Widget _buildPage(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final formats = RecordStatisticsFormats.forLocale(loc.localeName);
    final points = widget.kind == RecordStatisticsKind.points;
    final tone = points
        ? DashboardNotebookTone.lilac
        : DashboardNotebookTone.sage;
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.recordStatistics),
        actions: [
          ListenableBuilder(
            listenable: controller,
            builder: (_, _) => IconButton(
              tooltip: loc.refreshList,
              onPressed: controller.loading || !_isCurrent()
                  ? null
                  : controller.retry,
              icon: const Icon(Icons.refresh),
            ),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final data = controller.data;
          final hasChart =
              data != null && data.hasChartData && data.months.isNotEmpty;
          if (!hasChart) _presentation = null;
          final error = controller.error;
          final unit = points
              ? loc.pointsUnit
              : (widget.currency ?? data?.currency ?? '').trim();
          final theme = Theme.of(context);
          final accent = tone.accent(context);
          final failureMessage = _failureMessage(loc, error);

          return Scrollbar(
            controller: _scroll,
            child: ListView(
              controller: _scroll,
              key: const ValueKey('record-statistics-scroll'),
              padding: const EdgeInsets.all(12),
              children: [
                RecordStatisticsNotebookCard(
                  tone: tone,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        points
                            ? Icons.stars_outlined
                            : Icons.auto_stories_outlined,
                        color: accent,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.accountName,
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        loc.lastTwelveMonths,
                        style: theme.textTheme.labelLarge,
                      ),
                      if (data != null && data.months.isNotEmpty)
                        Text(
                          '${formats.month(data.months.first.month)} – '
                          '${formats.month(data.months.last.month)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      if (hasChart) ...[
                        const SizedBox(height: 8),
                        Text(
                          loc.statisticsPeriodNet,
                          style: theme.textTheme.labelLarge,
                        ),
                        Text(
                          key: const ValueKey('record-statistics-period-net'),
                          _withUnit(formats.value(data.periodNet), unit),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: data.periodNet < 0
                                ? theme.colorScheme.error
                                : accent,
                          ),
                        ),
                      ],
                      if (data != null && (hasChart || data.total != 0)) ...[
                        const SizedBox(height: 4),
                        Text(
                          key: const ValueKey(
                            'record-statistics-account-total',
                          ),
                          '${loc.statisticsAccountTotal} · '
                          '${_withUnit(formats.value(data.total), unit)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                if (controller.loading) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                ],
                if (error != null || (!hasChart && !controller.loading)) ...[
                  const SizedBox(height: 12),
                  RecordStatisticsNotebookCard(
                    tone: error == null ? tone : DashboardNotebookTone.clay,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          error == null
                              ? Icons.bar_chart_rounded
                              : Icons.error_outline,
                          color: error == null
                              ? accent
                              : theme.colorScheme.error,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          error == null ? loc.statisticsNoData : failureMessage,
                        ),
                        if (error != null && !controller.accountUnavailable)
                          TextButton(
                            onPressed: controller.loading
                                ? null
                                : controller.retry,
                            child: Text(loc.retry),
                          ),
                      ],
                    ),
                  ),
                ],
                if (hasChart)
                  ..._chart(
                    context,
                    data: data,
                    formats: formats,
                    tone: tone,
                    unit: unit,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _failureMessage(AppLocalizations loc, Object? error) {
    if (controller.accountUnavailable) return loc.ledgerQuickAccountMissing;
    if (widget.service?.sharedLedgerId == null) return loc.dashboardLoadFailed;
    final code = error is PostgrestException ? error.code : null;
    return code == 'PGRST202'
        ? loc.sharedLedgerStatisticsUnavailable
        : '${loc.sharedLedgerStatisticsLoadFailed}${code == null ? '' : ' ($code)'}';
  }

  String _withUnit(String value, String unit) =>
      unit.isEmpty ? value : '$value $unit';

  List<Widget> _chart(
    BuildContext context, {
    required ModelRecordStatistics data,
    required RecordStatisticsFormats formats,
    required DashboardNotebookTone tone,
    required String unit,
  }) {
    final loc = AppLocalizations.of(context)!;
    final series = data.series(cumulative: _cumulative);
    final currentYear = DateTime.now().year;
    var presentation = _presentation;
    if (presentation == null ||
        !presentation.matches(
          series: series,
          formats: formats,
          currentYear: currentYear,
        )) {
      _presentation = presentation = RecordStatisticsPresentation(
        series: series,
        formats: formats,
        currentYear: currentYear,
      );
    }
    final rows = presentation.rows;
    final match = rows.indexWhere((row) => row.month == _selectedMonth);
    final index = match < 0 ? 0 : match;
    void select(int index) =>
        setState(() => _selectedMonth = rows[index].month);
    final mode = _cumulative ? loc.cumulativeMonthly : loc.monthlyNet;
    return [
      const SizedBox(height: 12),
      RecordStatisticsNotebookCard(
        tone: tone,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(loc.monthlyNet),
                  selected: !_cumulative,
                  onSelected: (_) => setState(() => _cumulative = false),
                ),
                ChoiceChip(
                  label: Text(loc.cumulativeMonthly),
                  selected: _cumulative,
                  onSelected: (_) => setState(() => _cumulative = true),
                ),
              ],
            ),
            Text(
              loc.statisticsTapMonth,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            RecordStatisticsMonthChart(
              series: series,
              rows: rows,
              selected: index,
              onSelected: select,
              accent: tone.accent(context),
              unit: unit,
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      RecordStatisticsMonthDetail(
        row: rows[index],
        value: series.values[index],
        mode: mode,
        unit: unit,
        older: index + 1 < rows.length ? () => select(index + 1) : null,
        newer: index > 0 ? () => select(index - 1) : null,
        tone: tone,
      ),
    ];
  }
}
