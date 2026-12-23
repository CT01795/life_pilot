import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/record_statistics/model_ledger_record_tile.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_page_footer.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

Widget buildLedgerRecordSliver({
  required int recordCount,
  required IndexedWidgetBuilder recordBuilder,
  required LedgerRecordDayGroup Function(int index) groupAt,
  required LedgerAccountFooter footer,
  required VoidCallback onLoadMore,
}) => SliverList.builder(
  addAutomaticKeepAlives: false,
  itemCount: recordCount + (footer == LedgerAccountFooter.hidden ? 0 : 1),
  itemBuilder: (context, index) {
    if (index == recordCount) {
      return WidgetsLedgerPageFooter(state: footer, onLoadMore: onLoadMore);
    }
    final record = recordBuilder(context, index);
    final group = groupAt(index);
    if (index > 0 && groupAt(index - 1) == group) return record;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LedgerDayHeading(group: group),
        record,
      ],
    );
  },
);

class _LedgerDayHeading extends StatelessWidget {
  const _LedgerDayHeading({required this.group});

  static final _dateFormats = <String, DateFormat>{};
  final LedgerRecordDayGroup group;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final accent = DashboardNotebookTone.clay.accent(context);
    final label = switch (group.day) {
      final date? =>
        _dateFormats
            .putIfAbsent(
              loc.localeName,
              () => DateFormat.yMMMEd(loc.localeName),
            )
            .format(date),
      null => loc.ledgerUndated,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(Icons.event_note_outlined, size: 18, color: accent),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                group.reserved
                    ? '${loc.recordCategoryReserved} · $label'
                    : label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
