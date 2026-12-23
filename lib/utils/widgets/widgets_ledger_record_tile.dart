import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/record_statistics/model_ledger_record_tile.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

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
  }) : _grouped = false;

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
       currency = data.currency,
       _grouped = true;

  final String description;
  final DateTime? date;
  final String primaryCategory;
  final num? value;
  final bool points;
  final bool _grouped;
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
    final time = _grouped
        ? (date == null
              ? ''
              : DateFormat.Hm(loc.localeName).format(date!.toLocal()))
        : formatLedgerRecordTime(date, locale: loc.localeName);
    final category = RecordCategories.label(loc, primaryCategory);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = points
        ? DashboardNotebookTone.lilac
        : DashboardNotebookTone.honey;
    final ink = accent.accent(context);
    final amountColor = switch (amount) {
      final number? when number < 0 => colors.error,
      final number? when number > 0 => DashboardNotebookTone.sage.accent(
        context,
      ),
      _ => colors.onSurfaceVariant,
    };
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: notebookPaper(context),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: ink.withValues(alpha: .22)),
      ),
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 9, 8, 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      description,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          time.isEmpty ? category : '$time · $category',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: ink,
                          ),
                        ),
                        Text(
                          formatted,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: amountColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: loc.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: onDelete,
                ),
            ],
          ),
        ),
      ),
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
