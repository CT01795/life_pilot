import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Shows an already loaded record. Never reads or mutates the record itself.
Future<bool> confirmRecordDeletion(
  BuildContext context, {
  required RouteViewScope scope,
  required String title,
  DateTime? date,
  DateTime? endDate,
  String? account,
  String? amount,
  String? hint,
}) async {
  bool current() => context.mounted && scope.isCurrent();
  if (!current()) return false;
  final confirmed = await showProtectedDialog<bool>(
    context: context,
    scope: (changes: scope.changes, isCurrent: current),
    builder: (dialog) {
      final loc = AppLocalizations.of(dialog)!;
      final theme = Theme.of(dialog);
      final colors = theme.colorScheme;
      final ink = DashboardNotebookTone.clay.accent(dialog);
      final formatter = DateFormat.yMMMd(loc.localeName);
      final day = date?.toLocal(), last = endDate?.toLocal();
      final dateLabel = day == null
          ? loc.ledgerUndated
          : last == null || DateUtils.isSameDay(day, last)
          ? formatter.format(day)
          : '${formatter.format(day)} – ${formatter.format(last)}';
      return AlertDialog(
        backgroundColor: notebookPaper(dialog),
        icon: Icon(Icons.delete_outline, color: ink),
        title: Text(loc.confirmDelete),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: ink.withValues(alpha: .09),
                border: Border.all(color: ink.withValues(alpha: .23)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title.trim().isNotEmpty)
                    Text(title, style: theme.textTheme.titleMedium),
                  Text('${loc.recordDate} · $dateLabel'),
                  if (account != null && account.trim().isNotEmpty)
                    Text('${loc.accountName} · $account'),
                  if (amount != null)
                    Text(
                      amount,
                      style: theme.textTheme.titleMedium?.copyWith(color: ink),
                    ),
                ],
              ),
            ),
            if (hint != null) ...[const SizedBox(height: 10), Text(hint)],
          ],
        ),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(loc.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(loc.delete),
          ),
        ],
      );
    },
  );
  return confirmed == true && current();
}
