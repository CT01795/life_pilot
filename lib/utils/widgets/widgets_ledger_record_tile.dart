import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/record_statistics/model_ledger_record_tile.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/record_categories.dart';

/// Presentation only: callers choose direct edit, proposal, or no action.
class WidgetsLedgerRecordTile extends StatelessWidget {
  const WidgetsLedgerRecordTile({
    required this.description,
    required this.date,
    required this.primaryCategory,
    required this.value,
    required this.points,
    this.currency,
    this.onEdit,
    this.onDelete,
    super.key,
  });

  WidgetsLedgerRecordTile.fromData({
    required LedgerRecordTileData data,
    super.key,
    this.onEdit,
    this.onDelete,
  }) : description = data.description,
       date = data.date,
       primaryCategory = data.primaryCategory,
       value = data.value,
       points = data.points,
       currency = data.currency;

  final String description;
  final DateTime? date;
  final String primaryCategory;
  final num? value;
  final bool points;
  static final _formatters = <(String, bool), NumberFormat>{};
  final String? currency;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final formatter = _formatters.putIfAbsent((
      loc.localeName,
      points,
    ), () => NumberFormat(points ? '#,##0' : '#,##0.####', loc.localeName));
    final amount = value;
    final formatted = amount == null
        ? '—'
        : '${amount > 0 ? '+' : ''}${formatter.format(amount)} ${currency ?? ''}'
              .trim();
    final time = formatLedgerRecordTime(date, locale: loc.localeName);
    final category = '[${RecordCategories.label(loc, primaryCategory)}]';
    return ListTile(
      title: Text(description, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Row(
        children: [
          Expanded(
            child: Text(
              time.isEmpty ? category : '$time  $category',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              formatted,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: amount == null
                    ? null
                    : amount >= 0
                    ? Colors.green
                    : Colors.red,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
      trailing: onDelete == null
          ? null
          : IconButton(
              tooltip: loc.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
      onTap: onEdit,
    );
  }
}

/// Ledger timestamps use the viewer's local date and locale in every mode.
String formatLedgerRecordTime(
  DateTime? date, {
  required String locale,
  DateTime? now,
}) {
  if (date == null) return '';
  final local = date.toLocal();
  final today = (now ?? DateTime.now()).toLocal();
  if (local.year != today.year) {
    return DateFormat.yMd(locale).add_Hm().format(local);
  }
  if (local.month != today.month || local.day != today.day) {
    return DateFormat.Md(locale).add_Hm().format(local);
  }
  return DateFormat.Hm(locale).format(local);
}
