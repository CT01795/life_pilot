import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/record_statistics_presentation.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

class RecordStatisticsNotebookCard extends StatelessWidget {
  const RecordStatisticsNotebookCard({
    super.key,
    required this.tone,
    required this.child,
  });

  final DashboardNotebookTone tone;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    elevation: 0,
    color: notebookPaper(context),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: BorderSide(color: tone.accent(context).withValues(alpha: .25)),
    ),
    child: Padding(padding: const EdgeInsets.all(12), child: child),
  );
}

/// A single, non-scrolling timeline; hit targets also have full month labels
/// and can be reached with the large navigation buttons in the detail panel.
class RecordStatisticsMonthChart extends StatelessWidget {
  const RecordStatisticsMonthChart({
    super.key,
    required this.series,
    required this.rows,
    required this.selected,
    required this.onSelected,
    required this.accent,
    required this.unit,
  });

  final RecordStatisticsSeries series;
  final List<RecordStatisticsDisplayRow> rows;
  final int selected;
  final ValueChanged<int> onSelected;
  final Color accent;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final decimal = MaterialLocalizations.of(context).formatDecimal;
    const zero = 54.0;
    return LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          PositionedDirectional(
            start: 0,
            end: 0,
            top: zero,
            child: Divider(height: 1, color: scheme.outline),
          ),
          Row(
            children: [
              for (var i = rows.length - 1; i >= 0; i--)
                Expanded(
                  child: Semantics(
                    key: ValueKey(('record-chart-month', rows[i].month)),
                    button: true,
                    selected: i == selected,
                    excludeSemantics: true,
                    label: '${rows[i].monthLabel}: ${rows[i].valueLabel} $unit'
                        .trim(),
                    onTap: () => onSelected(i),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => onSelected(i),
                      child: Column(
                        children: [
                          SizedBox(
                            height: zero * 2,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (i == selected)
                                  Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: accent.withValues(alpha: .13),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                _MonthMark(
                                  value: series.values[i],
                                  maximum: series.maximum,
                                  zero: zero,
                                  color: series.values[i] < 0
                                      ? scheme.error
                                      : accent,
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                key: ValueKey((
                                  'record-axis-month',
                                  rows[i].month,
                                )),
                                box.maxWidth >= 640
                                    ? rows[i].axisLabel
                                    : decimal(rows[i].month.month),
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      fontWeight: i == selected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonthMark extends StatelessWidget {
  const _MonthMark({
    required this.value,
    required this.maximum,
    required this.zero,
    required this.color,
  });

  final num value;
  final double maximum;
  final double zero;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final height = value == 0
        ? 3.0
        : (value.abs() / maximum * (zero - 4)).clamp(2.0, zero - 4).toDouble();
    return Positioned(
      top: value < 0 ? zero : zero - (value == 0 ? height / 2 : height),
      height: height,
      left: 3,
      right: 3,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 24),
          child: SizedBox.expand(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RecordStatisticsMonthDetail extends StatelessWidget {
  const RecordStatisticsMonthDetail({
    super.key,
    required this.row,
    required this.value,
    required this.mode,
    required this.unit,
    required this.older,
    required this.newer,
    required this.tone,
  });

  final RecordStatisticsDisplayRow row;
  final num value;
  final String mode;
  final String unit;
  final VoidCallback? older;
  final VoidCallback? newer;
  final DashboardNotebookTone tone;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return RecordStatisticsNotebookCard(
      tone: tone,
      child: Row(
        children: [
          IconButton(
            tooltip: loc.previousMonth,
            onPressed: older,
            icon: const BackButtonIcon(),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  Text(row.monthLabel, textAlign: TextAlign.center),
                  Text(
                    mode,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium,
                  ),
                  Text(
                    key: ValueKey(('record-chart-value', row.month)),
                    [row.valueLabel, if (unit.isNotEmpty) unit].join(' '),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: value < 0
                          ? theme.colorScheme.error
                          : tone.accent(context),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: loc.nextMonth,
            onPressed: newer,
            icon: Icon(
              Directionality.of(context) == TextDirection.ltr
                  ? Icons.chevron_right
                  : Icons.chevron_left,
            ),
          ),
        ],
      ),
    );
  }
}
