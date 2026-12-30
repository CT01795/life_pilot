import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

String _repeatLabel(CalendarRepeatRule rule, AppLocalizations loc) =>
    rule == CalendarRepeatRule.once ? loc.calendarRepeatNone : rule.label(loc);

String? _repeatStartLabel(BuildContext context, DateTime? start) {
  if (start == null) return null;
  final date = MaterialLocalizations.of(context).formatFullDate(start);
  return '${AppLocalizations.of(context)!.startDate} · $date';
}

class CalendarRepeatSettingTile extends StatelessWidget {
  const CalendarRepeatSettingTile({
    super.key,
    required this.rule,
    this.start,
    required this.onTap,
  });

  final CalendarRepeatRule rule;
  final DateTime? start;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final startLabel = _repeatStartLabel(context, start);
    return ListTile(
      leading: Icon(
        Icons.repeat_rounded,
        color: DashboardNotebookTone.sage.accent(context),
      ),
      title: Text(loc.calendarRepeatSettings),
      subtitle: Text([_repeatLabel(rule, loc), ?startLabel].join('\n')),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

Future<CalendarRepeatRule?> showCalendarRepeatDialog({
  required BuildContext context,
  required DateTime? start,
  required CalendarRepeatRule rule,
  required RouteViewScope? scope,
}) => showProtectedDialog<CalendarRepeatRule>(
  context: context,
  scope: scope,
  builder: (_) =>
      _CalendarRepeatDialog(start: start, initialRule: rule, scope: scope),
);

class _CalendarRepeatDialog extends StatefulWidget {
  const _CalendarRepeatDialog({
    required this.start,
    required this.initialRule,
    required this.scope,
  });

  final DateTime? start;
  final CalendarRepeatRule initialRule;
  final RouteViewScope? scope;

  @override
  State<_CalendarRepeatDialog> createState() => _CalendarRepeatDialogState();
}

class _CalendarRepeatDialogState extends State<_CalendarRepeatDialog> {
  static const _advanced = {
    CalendarRepeatRule.everyTwoWeeks,
    CalendarRepeatRule.everyTwoMonths,
  };

  late CalendarRepeatRule _draft = widget.initialRule;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ink = DashboardNotebookTone.sage.accent(context);
    final paper = notebookPaper(context);
    final startLabel = _repeatStartLabel(context, widget.start);
    const radius = BorderRadius.all(Radius.circular(12));

    Widget option(CalendarRepeatRule rule) {
      final selected = _draft == rule;
      return ListTile(
        shape: const RoundedRectangleBorder(borderRadius: radius),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        visualDensity: VisualDensity.compact,
        leading: Icon(
          rule == CalendarRepeatRule.once
              ? Icons.event_available_outlined
              : Icons.repeat_rounded,
        ),
        title: Text(_repeatLabel(rule, loc)),
        trailing: Icon(
          selected ? Icons.check_circle : Icons.radio_button_unchecked,
        ),
        selected: selected,
        selectedColor: ink,
        selectedTileColor: ink.withValues(alpha: .12),
        onTap: () => setState(() => _draft = rule),
      );
    }

    return AlertDialog(
      backgroundColor: paper,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      scrollable: true,
      title: Text(loc.calendarRepeatSettings),
      content: SizedBox(
        width: 390,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: ink.withValues(alpha: .10),
                borderRadius: radius,
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (startLabel != null) Text(startLabel),
                      Text(
                        _repeatLabel(_draft, loc),
                        key: const ValueKey('calendar-repeat-preview'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: ink,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            for (final rule in CalendarRepeatRule.values)
              if (!_advanced.contains(rule)) option(rule),
            ExpansionTile(
              initiallyExpanded: _advanced.contains(widget.initialRule),
              title: Text(loc.calendarEditorAdvanced),
              subtitle: _advanced.contains(_draft)
                  ? Text(_repeatLabel(_draft, loc))
                  : null,
              tilePadding: const EdgeInsets.symmetric(horizontal: 8),
              shape: const Border(),
              collapsedShape: const Border(),
              children: [for (final rule in _advanced) option(rule)],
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
          onPressed: () {
            if (widget.scope?.isCurrent() == false) return;
            Navigator.pop(context, _draft);
          },
          child: Text(loc.confirm),
        ),
      ],
    );
  }
}
