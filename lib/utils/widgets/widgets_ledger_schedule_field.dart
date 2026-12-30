import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// Shared layout only. The editor owns the draft and picker lifecycle.
class WidgetsLedgerScheduleField extends StatelessWidget {
  const WidgetsLedgerScheduleField({
    super.key,
    required this.value,
    required this.onDate,
    required this.onTime,
    required this.onToday,
  });

  final DateTime value;
  final VoidCallback? onDate, onTime, onToday;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    final usableWidth =
        MediaQuery.sizeOf(context).width -
        MediaQuery.paddingOf(context).horizontal;
    // The parent dialog uses 24 px of horizontal inset and 32 px of padding.
    final stacked =
        usableWidth < 376 || MediaQuery.textScalerOf(context).scale(14) > 19;
    final date = _ScheduleTile(
      icon: Icons.calendar_today_outlined,
      title: loc.recordDate,
      value: DateFormat.yMd(loc.localeName).format(value),
      onTap: onDate,
    );
    final time = _ScheduleTile(
      icon: Icons.access_time,
      title: loc.recordTime,
      value: MaterialLocalizations.of(
        context,
      ).formatTimeOfDay(TimeOfDay.fromDateTime(value)),
      onTap: onTime,
    );
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: chrome.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (stacked)
            Column(
              children: [
                date,
                Divider(height: 1, color: chrome.line),
                time,
              ],
            )
          else
            Row(
              children: [
                Expanded(child: date),
                SizedBox(
                  width: 1,
                  height: 36,
                  child: ColoredBox(color: chrome.line),
                ),
                Expanded(child: time),
              ],
            ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: TextButton.icon(
              onPressed: DateUtils.isSameDay(value, DateTime.now())
                  ? null
                  : onToday,
              icon: const Icon(Icons.today_outlined, size: 17),
              label: Text(loc.ledgerRecordBackToToday),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title, value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: DashboardNotebookTone.honey.accent(context),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.labelMedium),
                Text(value, style: Theme.of(context).textTheme.titleSmall),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
