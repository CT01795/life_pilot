import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/record_statistics/model_ledger_record_tile.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_page_footer.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

typedef LedgerRecordBuilder =
    Widget Function(
      BuildContext context,
      int index,
      bool expanded,
      VoidCallback toggle,
    );

/// Expansion belongs to the current viewport, not to individual lazy rows.
/// The parent replaces the viewport on changes to the filter or account scope.
class WidgetsLedgerRecordSliver extends StatefulWidget {
  const WidgetsLedgerRecordSliver({
    super.key,
    required this.recordCount,
    required this.recordIdAt,
    required this.recordBuilder,
    required this.groupAt,
    required this.footer,
    required this.onLoadMore,
  });

  final int recordCount;
  final String Function(int) recordIdAt;
  final LedgerRecordBuilder recordBuilder;
  final LedgerRecordDayGroup Function(int) groupAt;
  final LedgerAccountFooter footer;
  final VoidCallback onLoadMore;

  @override
  State<WidgetsLedgerRecordSliver> createState() =>
      _WidgetsLedgerRecordSliverState();
}

class _WidgetsLedgerRecordSliverState extends State<WidgetsLedgerRecordSliver> {
  final _expanded = <String>{};

  void _toggle(String id) => setState(() {
    if (!_expanded.add(id)) _expanded.remove(id);
  });

  @override
  Widget build(BuildContext context) {
    final indices = {
      for (var index = 0; index < widget.recordCount; index++)
        widget.recordIdAt(index): index,
    };
    _expanded.retainWhere(indices.containsKey);
    return SliverList.builder(
      addAutomaticKeepAlives: false,
      findChildIndexCallback: (key) =>
          key is ValueKey<String> ? indices[key.value] : null,
      itemCount:
          widget.recordCount +
          (widget.footer == LedgerAccountFooter.hidden ? 0 : 1),
      itemBuilder: (context, index) {
        if (index == widget.recordCount) {
          return WidgetsLedgerPageFooter(
            state: widget.footer,
            onLoadMore: widget.onLoadMore,
          );
        }
        final id = widget.recordIdAt(index);
        final group = widget.groupAt(index);
        return Column(
          key: ValueKey(id),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (index == 0 || widget.groupAt(index - 1) != group)
              _LedgerDayHeading(group: group),
            widget.recordBuilder(
              context,
              index,
              _expanded.contains(id),
              () => _toggle(id),
            ),
          ],
        );
      },
    );
  }
}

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
