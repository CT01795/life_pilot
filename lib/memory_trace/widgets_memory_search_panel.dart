import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/model_memory_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_search_panel.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

class WidgetsMemorySearchPanel extends StatelessWidget {
  const WidgetsMemorySearchPanel({
    super.key,
    required this.state,
    this.onToggle,
  });

  final MemorySearchPanel state;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    if (!state.visible && onToggle == null) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final ink = DashboardNotebookTone.lilac.accent(context);
    final dates = DateFormat.yMMMd(loc.localeName);
    final filter = state.filter;
    final summary = [
      if (filter.keywords.isNotEmpty) filter.keywords,
      if (filter.startDate case final date?)
        '${loc.startDate} · ${dates.format(date)}',
      if (filter.endDate case final date?)
        '${loc.endDate} · ${dates.format(date)}',
      ...filter.tags,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Material(
        color: notebookPaper(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: ink.withValues(alpha: .24)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onToggle != null)
              ListTile(
                dense: true,
                leading: Icon(Icons.manage_search_rounded, color: ink),
                title: Text(loc.search),
                subtitle: !state.visible && summary.isNotEmpty
                    ? Text(
                        summary.join('  •  '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      )
                    : null,
                trailing: Icon(
                  state.visible ? Icons.expand_less : Icons.expand_more,
                ),
                onTap: onToggle,
              ),
            if (state.visible)
              buildEventSearchPanel(
                loc: loc,
                captureDateScope: state.captureDateScope,
                filter: filter,
                textController: state.text,
                showDate: true,
                compactDates: true,
                onChanged: state.changeKeywords,
                onSubmitted: state.submitKeywords,
                onRemoveTag: state.removeTag,
                onStart: state.updateStart,
                onEnd: state.updateEnd,
              ),
          ],
        ),
      ),
    );
  }
}
