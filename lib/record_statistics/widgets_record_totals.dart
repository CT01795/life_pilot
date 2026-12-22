import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/controller_record_statistics.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/record_statistics_formats.dart';
import 'package:life_pilot/record_statistics/page_record_statistics.dart';
import 'package:life_pilot/record_statistics/service_record_statistics.dart';
import 'package:life_pilot/record_statistics/service_offline_record_statistics.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class WidgetsRecordTotals extends StatefulWidget {
  final String accountId;
  final String accountName;
  final RecordStatisticsKind kind;
  final String? currency;
  final num? total;
  final Object? revision;
  final bool showStatistics;
  final ServiceRecordStatistics? service;
  final ServiceOfflineRecordStatistics? offline;
  const WidgetsRecordTotals({
    super.key,
    required this.accountId,
    this.accountName = '',
    required this.kind,
    this.currency,
    this.total,
    this.revision,
    this.showStatistics = true,
    this.service,
    this.offline,
  });
  @override
  State<WidgetsRecordTotals> createState() => _WidgetsRecordTotalsState();
}

class _WidgetsRecordTotalsState extends State<WidgetsRecordTotals> {
  late ControllerRecordStatistics controller;
  bool _reloadScheduled = false;
  bool _openingChart = false;
  void _create() {
    _reloadScheduled = false;
    controller = ControllerRecordStatistics(
      auth: widget.offline == null ? context.read<ControllerAuth>() : null,
      offline: widget.offline,
      accountId: widget.accountId,
      kind: widget.kind,
      currency: widget.currency,
      service: widget.service,
    );
    unawaited(controller.load(knownTotal: widget.total));
  }

  @override
  void initState() {
    super.initState();
    _create();
  }

  @override
  void didUpdateWidget(covariant WidgetsRecordTotals oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accountId != widget.accountId ||
        oldWidget.kind != widget.kind ||
        oldWidget.currency != widget.currency ||
        oldWidget.service != widget.service ||
        oldWidget.offline != widget.offline) {
      controller.dispose();
      _create();
    } else if (oldWidget.total != widget.total ||
        oldWidget.revision != widget.revision) {
      if (!_reloadScheduled) {
        _reloadScheduled = true;
        final target = controller;
        scheduleMicrotask(() {
          if (!mounted || !identical(target, controller)) return;
          _reloadScheduled = false;
          unawaited(controller.load(force: true, knownTotal: widget.total));
        });
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _openChart() async {
    if (_openingChart || !mounted) return;
    final source = controller;
    final target = widget;
    final inScope = source.captureViewScope();
    bool current() => mounted && identical(source, controller) && inScope();
    final scope = inheritRouteViewScope(context, (
      changes: source,
      isCurrent: current,
    ));
    if (!scope.isCurrent()) return;
    setState(() => _openingChart = true);
    try {
      await runWithSourceRouteScope(context, scope, (chartScope) async {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => WidgetsRouteScope(
              changes: chartScope.changes,
              isCurrent: chartScope.isCurrent,
              child: PageRecordStatistics(
                accountId: target.accountId,
                accountName: target.accountName,
                kind: target.kind,
                currency: target.currency,
                service: target.service,
                offline: target.offline,
              ),
            ),
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _openingChart = false);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final loc = AppLocalizations.of(context)!;
      final data = controller.data;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RecordTotalsDisplay(
            points: widget.kind == RecordStatisticsKind.points,
            currency: widget.currency,
            total: data?.total,
            month: data?.month,
            today: data?.today,
          ),
          if (controller.loading) const LinearProgressIndicator(),
          if (controller.accountUnavailable)
            Text(loc.ledgerQuickAccountMissing)
          else if (controller.error != null)
            TextButton.icon(
              onPressed: controller.loading ? null : controller.retry,
              icon: const Icon(Icons.refresh),
              label: Text(loc.retry),
            ),
          if (widget.showStatistics)
            Align(
              alignment: Alignment.centerLeft,
              child: Tooltip(
                message: loc.viewCharts,
                child: TextButton.icon(
                  icon: const Icon(Icons.bar_chart),
                  label: Text(loc.recordStatistics),
                  onPressed: _openingChart || controller.accountUnavailable
                      ? null
                      : _openChart,
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Shared presentation for owned and shared accounts. No queries are issued here.
class RecordTotalsDisplay extends StatelessWidget {
  const RecordTotalsDisplay({
    required this.points,
    this.currency,
    this.total,
    this.month,
    this.today,
    super.key,
  });
  final bool points;
  final String? currency;
  final num? total, month, today;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final formats = RecordStatisticsFormats.forLocale(loc.localeName);
    String value(num? number) => number == null
        ? '—'
        : '${formats.value(number)} ${points ? loc.pointsUnit : currency ?? ''}'
              .trim();
    Widget row(String label, num? number) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        runSpacing: 4,
        children: [
          Text(label),
          Text(
            value(number),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: number != null && number < 0
                  ? Theme.of(context).colorScheme.error
                  : null,
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row(points ? loc.totalPoints : loc.totalIncomeExpense, total),
        row(points ? loc.monthlyPoints : loc.monthlyIncomeExpense, month),
        row(points ? loc.todayPoints : loc.todayIncomeExpense, today),
      ],
    );
  }
}
