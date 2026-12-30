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
  }) : _grouped = false,
       secondaryCategory = null,
       expanded = false,
       onToggle = null;

  WidgetsLedgerRecordTile.fromData({
    required LedgerRecordTileData data,
    super.key,
    this.onEdit,
    this.onDelete,
    required this.expanded,
    required this.onToggle,
  }) : description = data.description,
       date = data.date,
       primaryCategory = data.primaryCategory,
       secondaryCategory = data.secondaryCategory,
       value = data.value,
       points = data.points,
       currency = data.currency,
       _grouped = true;

  final String description;
  final DateTime? date;
  final String primaryCategory;
  final String? secondaryCategory;
  final num? value;
  final bool points;
  final bool _grouped;
  final bool expanded;
  final VoidCallback? onToggle;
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
    final unit = _grouped && points ? loc.pointsUnit : currency ?? '';
    final formatted = amount == null
        ? '—'
        : '${amount > 0 ? '+' : ''}${formatter.format(amount)} $unit'.trim();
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
    if (_grouped) {
      return _buildGrouped(context, loc, formatted, time, category, ink);
    }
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

  Widget _buildGrouped(
    BuildContext context,
    AppLocalizations loc,
    String formatted,
    String time,
    String category,
    Color ink,
  ) {
    final theme = Theme.of(context);
    final notes = description.trim();
    final secondary = secondaryCategory?.trim() ?? '';
    final toggle = notes.isNotEmpty || secondary.isNotEmpty ? onToggle : null;
    final open = expanded && toggle != null;
    final lineBreak = notes.indexOf(RegExp(r'[\r\n]'));
    final summary = lineBreak < 0 ? notes : notes.substring(0, lineBreak);
    final tone = switch (value) {
      final amount? when amount > 0 => DashboardNotebookTone.sage,
      final amount? when amount < 0 => DashboardNotebookTone.clay,
      _ => null,
    };
    final amountInk =
        tone?.accent(context) ?? theme.colorScheme.onSurfaceVariant;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: notebookPaper(context),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: NotebookChrome.of(context).line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  expanded: toggle == null ? null : open,
                  child: InkWell(
                    onTap: toggle,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        12,
                        9,
                        4,
                        9,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (summary.isNotEmpty && !open) ...[
                            Text(
                              summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                time.isEmpty ? category : '$time · $category',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: ink,
                                ),
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color:
                                      tone?.paperTint(context) ??
                                      theme.colorScheme.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    formatted,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: amountInk,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              if (toggle != null)
                                Tooltip(
                                  message: open
                                      ? loc.collapseSection
                                      : loc.expandSection,
                                  child: Icon(
                                    open
                                        ? Icons.expand_less
                                        : Icons.expand_more,
                                    size: 20,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (onEdit != null)
                IconButton(
                  tooltip: loc.edit,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onEdit,
                ),
              if (onDelete != null)
                IconButton(
                  tooltip: loc.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: onDelete,
                ),
            ],
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 10),
                  if (notes.isNotEmpty)
                    SelectableText(
                      description,
                      style: theme.textTheme.bodyMedium,
                    ),
                  if (secondary.isNotEmpty)
                    Text('${loc.secondaryCategoryLabel} · $secondary'),
                ],
              ),
            ),
        ],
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
