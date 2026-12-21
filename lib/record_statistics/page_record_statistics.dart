import 'dart:async';
import 'dart:math' as math;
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
  bool cumulative = true;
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
          final currentYear = DateTime.now().year;
          final data = controller.data;
          final error = controller.error;
          final shared = widget.service?.sharedLedgerId != null;
          final code = error is PostgrestException ? error.code : null;
          final failureMessage = controller.accountUnavailable
              ? loc.ledgerQuickAccountMissing
              : !shared
              ? loc.dashboardLoadFailed
              : code == 'PGRST202'
              ? loc.sharedLedgerStatisticsUnavailable
              : '${loc.sharedLedgerStatisticsLoadFailed}${code == null ? '' : ' ($code)'}';
          final hasChart = data != null && data.hasChartData;
          if (!hasChart && controller.loading) {
            _presentation = null;
            return const Center(child: CircularProgressIndicator());
          }
          if (data == null || !hasChart) {
            _presentation = null;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (error != null) ...[
                      Text(failureMessage, textAlign: TextAlign.center),
                      if (!controller.accountUnavailable)
                        TextButton(
                          onPressed: controller.retry,
                          child: Text(loc.retry),
                        ),
                    ] else
                      Text(loc.statisticsNoData),
                  ],
                ),
              ),
            );
          }
          final series = data.series(cumulative: cumulative);
          final values = series.values;
          final maximum = series.maximum;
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
          final points = widget.kind == RecordStatisticsKind.points;
          final currency = widget.currency ?? data.currency;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (controller.loading) const LinearProgressIndicator(),
              if (error != null)
                ListTile(
                  leading: const Icon(Icons.error_outline),
                  title: Text(failureMessage),
                  trailing: TextButton(
                    onPressed: controller.loading ? null : controller.retry,
                    child: Text(loc.retry),
                  ),
                ),
              Text(
                widget.accountName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                points
                    ? '${loc.lastTwelveMonths} ${loc.pointsUnit}'
                    : loc.lastTwelveMonths,
              ),
              if (!points && currency != null && currency.trim().isNotEmpty)
                Text('${loc.currencyLabel}：${currency.trim()}'),
              Text(
                '${points ? loc.totalPoints : loc.totalIncomeExpense}：'
                '${formats.value(data.total)}'
                '${points
                    ? ' ${loc.pointsUnit}'
                    : currency == null
                    ? ''
                    : ' $currency'}',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(loc.cumulativeMonthly),
                    selected: cumulative,
                    onSelected: (_) => setState(() => cumulative = true),
                  ),
                  ChoiceChip(
                    label: Text(loc.monthlyNet),
                    selected: !cumulative,
                    onSelected: (_) => setState(() => cumulative = false),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: math.max(840, constraints.maxWidth),
                    height: 320,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < rows.length; i++)
                          Expanded(
                            child: Tooltip(
                              message:
                                  '${rows[i].monthLabel}: ${rows[i].valueLabel}',
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    height: 44,
                                    child: Text(
                                      key: ValueKey((
                                        'record-chart-value',
                                        rows[i].month,
                                      )),
                                      rows[i].valueLabel,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: values[i] < 0
                                            ? Theme.of(
                                                context,
                                              ).colorScheme.error
                                            : null,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    height: 180,
                                    child: Stack(
                                      children: [
                                        const Positioned(
                                          left: 0,
                                          right: 0,
                                          top: 89,
                                          child: Divider(height: 1),
                                        ),
                                        Positioned(
                                          left: 12,
                                          right: 12,
                                          top: values[i] < 0
                                              ? 90
                                              : 90 -
                                                    88 *
                                                        values[i].abs() /
                                                        maximum,
                                          height:
                                              88 * values[i].abs() / maximum,
                                          child: ColoredBox(
                                            color: values[i] < 0
                                                ? Theme.of(
                                                    context,
                                                  ).colorScheme.error
                                                : Theme.of(
                                                    context,
                                                  ).colorScheme.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    key: ValueKey((
                                      'record-axis-month',
                                      rows[i].month,
                                    )),
                                    rows[i].axisLabel,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 18),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < rows.length; i++)
                ListTile(
                  key: ValueKey(('record-month-row', rows[i].month)),
                  title: Text(rows[i].monthLabel),
                  subtitle: Text(
                    rows[i].valueLabel,
                    style: TextStyle(
                      color: values[i] < 0
                          ? Theme.of(context).colorScheme.error
                          : null,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
