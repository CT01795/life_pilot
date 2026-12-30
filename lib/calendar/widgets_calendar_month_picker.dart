import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<DateTime?> showCalendarMonthPicker({
  required BuildContext context,
  required DateTime visibleMonth,
  required DateTime today,
  required int firstYear,
  required RouteViewScope? scope,
}) => showProtectedDialog<DateTime>(
  context: context,
  scope: scope,
  builder: (_) => _CalendarMonthPicker(
    visibleMonth: visibleMonth,
    today: today,
    firstYear: math.min(firstYear, visibleMonth.year),
    lastYear: math.max(today.year + 15, visibleMonth.year),
  ),
);

class _CalendarMonthPicker extends StatefulWidget {
  const _CalendarMonthPicker({
    required this.visibleMonth,
    required this.today,
    required this.firstYear,
    required this.lastYear,
  });

  final DateTime visibleMonth, today;
  final int firstYear, lastYear;

  @override
  State<_CalendarMonthPicker> createState() => _CalendarMonthPickerState();
}

class _CalendarMonthPickerState extends State<_CalendarMonthPicker> {
  late DateTime _draft = DateTime(
    widget.visibleMonth.year,
    widget.visibleMonth.month,
  );
  bool _choosingYear = false;

  void _selectYear(int year) => setState(() {
    _draft = DateTime(year, _draft.month);
    _choosingYear = false;
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _buildDialog(
      context,
      // Leave room for the dialog insets and standard content padding.
      width: (constraints.maxWidth - 80).clamp(0, 400).toDouble(),
    ),
  );

  Widget _buildDialog(BuildContext context, {required double width}) {
    final loc = AppLocalizations.of(context)!;
    final material = MaterialLocalizations.of(context);
    final sage = DashboardNotebookTone.sage.accent(context);
    final clay = DashboardNotebookTone.clay.accent(context);
    final yearLabel = material.formatYear(_draft);
    return AlertDialog(
      scrollable: true,
      backgroundColor: notebookPaper(context),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      title: Text(loc.calendarChooseMonth),
      content: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: sage.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: loc.calendarPreviousYear,
                    onPressed: _draft.year > widget.firstYear
                        ? () => _selectYear(_draft.year - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: () =>
                          setState(() => _choosingYear = !_choosingYear),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(child: Text(yearLabel)),
                          Icon(
                            _choosingYear
                                ? Icons.expand_less
                                : Icons.expand_more,
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: loc.calendarNextYear,
                    onPressed: _draft.year < widget.lastYear
                        ? () => _selectYear(_draft.year + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_choosingYear)
              SizedBox(
                height: 220,
                child: YearPicker(
                  firstDate: DateTime(widget.firstYear),
                  lastDate: DateTime(widget.lastYear, 12, 31),
                  currentDate: widget.today,
                  selectedDate: _draft,
                  onChanged: (date) => _selectYear(date.year),
                ),
              )
            else ...[
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  _MonthMarker(
                    icon: Icons.bookmark_outline,
                    label: loc.calendarBrowsingMonth,
                    color: sage,
                  ),
                  _MonthMarker(
                    icon: Icons.today_outlined,
                    label: loc.calendarThisMonth,
                    color: clay,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildMonths(context, width),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => setState(() {
                  _draft = DateTime(widget.today.year, widget.today.month);
                  _choosingYear = false;
                }),
                icon: const Icon(Icons.today_outlined),
                label: Text(loc.calendarBackToThisMonth),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(loc.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _draft),
          child: Text(loc.go),
        ),
      ],
    );
  }

  Widget _buildMonths(BuildContext context, double width) {
    const gap = 8.0;
    final columns = width >= 255 ? 3 : 2;
    final tileWidth = math.max(0.0, (width - gap * (columns - 1)) / columns);
    final formatter = DateFormat.MMM(
      Localizations.localeOf(context).toString(),
    );
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (var month = 1; month <= 12; month++)
          SizedBox(
            width: tileWidth,
            child: _MonthTile(
              date: DateTime(_draft.year, month),
              formatter: formatter,
              selected: month == _draft.month,
              browsing:
                  _draft.year == widget.visibleMonth.year &&
                  month == widget.visibleMonth.month,
              today:
                  _draft.year == widget.today.year &&
                  month == widget.today.month,
              onTap: () =>
                  setState(() => _draft = DateTime(_draft.year, month)),
            ),
          ),
      ],
    );
  }
}

class _MonthMarker extends StatelessWidget {
  const _MonthMarker({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 4),
      Flexible(
        child: Text(label, style: Theme.of(context).textTheme.labelMedium),
      ),
    ],
  );
}

class _MonthTile extends StatelessWidget {
  const _MonthTile({
    required this.date,
    required this.formatter,
    required this.selected,
    required this.browsing,
    required this.today,
    required this.onTap,
  });

  final DateTime date;
  final DateFormat formatter;
  final bool selected, browsing, today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final sage = DashboardNotebookTone.sage.accent(context);
    final clay = DashboardNotebookTone.clay.accent(context);
    final label = [
      MaterialLocalizations.of(context).formatMonthYear(date),
      if (browsing) loc.calendarBrowsingMonth,
      if (today) loc.calendarThisMonth,
    ].join(', ');
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? sage.withValues(alpha: .14)
            : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(
            color: selected ? sage : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    formatter.format(date),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 3,
                    children: [
                      if (browsing)
                        Icon(Icons.bookmark_outline, size: 14, color: sage),
                      if (today)
                        Icon(Icons.today_outlined, size: 14, color: clay),
                      if (selected)
                        Icon(Icons.check_rounded, size: 14, color: sage),
                      if (!browsing && !today && !selected)
                        const SizedBox(height: 14),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
