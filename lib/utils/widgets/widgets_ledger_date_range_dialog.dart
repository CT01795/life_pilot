import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<({DateTime? start, DateTime? end})?> showLedgerDateRangeDialog({
  required BuildContext context,
  required RouteViewScope scope,
  required DateTime? start,
  required DateTime? end,
}) {
  final now = DateUtils.dateOnly(DateTime.now());
  return showProtectedDialog<({DateTime? start, DateTime? end})>(
    context: context,
    scope: scope,
    builder: (_) => _LedgerDateRangeDialog(start: start, end: end, today: now),
  );
}

enum _RangeEnd { start, end }

class _LedgerDateRangeDialog extends StatefulWidget {
  const _LedgerDateRangeDialog({
    required this.start,
    required this.end,
    required this.today,
  });

  final DateTime? start, end;
  final DateTime today;

  @override
  State<_LedgerDateRangeDialog> createState() => _LedgerDateRangeDialogState();
}

class _LedgerDateRangeDialogState extends State<_LedgerDateRangeDialog> {
  late DateTime? _start = widget.start;
  late DateTime? _end = widget.end;
  late DateTime _month = _monthOf(_start ?? _end ?? widget.today);
  late _RangeEnd _editing = _start != null && _end == null
      ? _RangeEnd.end
      : _RangeEnd.start;
  bool _cleared = false;

  static const _firstYear = 1900;
  int get _lastYear => widget.today.year + 100;

  DateTime _monthOf(DateTime day) =>
      DateTime(day.year.clamp(_firstYear, _lastYear), day.month);

  void _edit(_RangeEnd side) => setState(() {
    _editing = side;
    final day = side == _RangeEnd.start ? _start : _end;
    if (day != null) _month = _monthOf(day);
  });

  void _select(DateTime day) => setState(() {
    _cleared = false;
    if (_editing == _RangeEnd.start) {
      _start = day;
      if (_end?.isBefore(day) == true) _end = null;
      _editing = _RangeEnd.end;
    } else {
      if (_start?.isAfter(day) == true) {
        _end = _start;
        _start = day;
      } else {
        _end = day;
      }
    }
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final dates = MaterialLocalizations.of(context);
    final chrome = NotebookChrome.of(context);
    final theme = Theme.of(context);
    final hasRange = _start != null && _end != null;
    final previous = DateUtils.addMonthsToMonthDate(_month, -1);
    final next = DateUtils.addMonthsToMonthDate(_month, 1);
    final monthName = DateFormat.MMMM(loc.localeName);
    final offset = DateUtils.firstDayOffset(_month.year, _month.month, dates);
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);

    Widget endpoint(_RangeEnd side, String label, DateTime? value) {
      final active = _editing == side;
      return Expanded(
        child: Semantics(
          selected: active,
          child: OutlinedButton(
            onPressed: () => _edit(side),
            style: OutlinedButton.styleFrom(
              backgroundColor: active ? chrome.selected : null,
              foregroundColor: active ? chrome.selectedInk : chrome.ink,
              side: BorderSide(color: chrome.line),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            ),
            child: Column(
              children: [
                Text(label, textAlign: TextAlign.center),
                Text(
                  value == null ? '—' : dates.formatCompactDate(value),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AlertDialog(
      scrollable: true,
      backgroundColor: notebookPaper(context),
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      title: Text(loc.ledgerFilterDates),
      contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                endpoint(_RangeEnd.start, loc.startDate, _start),
                const SizedBox(width: 8),
                endpoint(_RangeEnd.end, loc.endDate, _end),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  tooltip: dates.previousMonthTooltip,
                  onPressed: previous.year < _firstYear
                      ? null
                      : () => setState(() => _month = previous),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: DropdownButton<int>(
                    value: _month.month,
                    isExpanded: true,
                    items: [
                      for (var i = 1; i <= 12; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text(
                            monthName.format(DateTime(2000, i)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (month) {
                      if (month != null) {
                        setState(() => _month = DateTime(_month.year, month));
                      }
                    },
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: DropdownButton<int>(
                    value: _month.year,
                    isExpanded: true,
                    menuMaxHeight: 280,
                    items: [
                      for (var i = _firstYear; i <= _lastYear; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text(
                            dates.formatYear(DateTime(i)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (year) {
                      if (year != null) {
                        setState(() => _month = DateTime(year, _month.month));
                      }
                    },
                  ),
                ),
                IconButton(
                  tooltip: dates.nextMonthTooltip,
                  onPressed: next.year > _lastYear
                      ? null
                      : () => setState(() => _month = next),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Text(
                      dates.narrowWeekdays[(dates.firstDayOfWeekIndex + i) % 7],
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            for (var row = 0; row * 7 < offset + days; row++)
              Row(
                children: [
                  for (var column = 0; column < 7; column++)
                    Expanded(
                      child: _dayCell(
                        row * 7 + column - offset + 1,
                        days,
                        dates,
                        chrome,
                        theme,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _start == null && _end == null
              ? null
              : () => setState(() {
                  _start = _end = null;
                  _editing = _RangeEnd.start;
                  _cleared = true;
                }),
          child: Text(loc.ledgerClearDates),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(loc.cancel),
        ),
        FilledButton(
          onPressed: hasRange || _cleared
              ? () => Navigator.pop(context, (start: _start, end: _end))
              : null,
          child: Text(loc.ledgerApplyDates),
        ),
      ],
    );
  }

  Widget _dayCell(
    int number,
    int days,
    MaterialLocalizations dates,
    NotebookChrome chrome,
    ThemeData theme,
  ) {
    if (number < 1 || number > days) return const SizedBox(height: 46);
    final day = DateTime(_month.year, _month.month, number);
    final endpoint =
        DateUtils.isSameDay(day, _start) || DateUtils.isSameDay(day, _end);
    final inside =
        _start != null &&
        _end != null &&
        !day.isBefore(_start!) &&
        !day.isAfter(_end!);
    return Semantics(
      button: true,
      selected: endpoint || inside,
      label: dates.formatFullDate(day),
      child: InkWell(
        onTap: () => _select(day),
        child: ExcludeSemantics(
          child: Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minHeight: 46),
            decoration: BoxDecoration(
              color: endpoint || inside ? chrome.selected : null,
              border: endpoint || DateUtils.isSameDay(day, widget.today)
                  ? Border.all(
                      color: DashboardNotebookTone.sage.accent(context),
                    )
                  : null,
              borderRadius: endpoint ? BorderRadius.circular(12) : null,
            ),
            child: Text(
              dates.formatDecimal(number),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: endpoint || inside ? chrome.selectedInk : chrome.ink,
                fontWeight: endpoint ? FontWeight.bold : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
