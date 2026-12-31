import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_search_scroll.dart';

typedef SearchFilterChip = ({String label, VoidCallback remove});

/// Presentation only: the caller owns the filters and their lifetime.
class WidgetsCollapsibleSearchPanel extends StatelessWidget {
  const WidgetsCollapsibleSearchPanel({
    super.key,
    required this.title,
    required this.activeFilters,
    required this.expanded,
    required this.onToggle,
    required this.buildFilters,
    required this.maxFilterHeight,
    required this.clearLabel,
    this.collapseHeaderLabel,
    this.collapseLabel,
    this.onClear,
    this.onRefresh,
    this.showRefresh = false,
  });

  final String title;
  final List<SearchFilterChip> activeFilters;
  final bool expanded;
  final VoidCallback onToggle;
  final WidgetBuilder buildFilters;
  final double maxFilterHeight;
  final String clearLabel;
  final String? collapseHeaderLabel;
  final String? collapseLabel;
  final VoidCallback? onClear;
  final VoidCallback? onRefresh;
  final bool showRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chrome = NotebookChrome.of(context);
    final loc = AppLocalizations.of(context)!;
    final showCollapseAction = collapseLabel != null && maxFilterHeight >= 120;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      color: notebookPaper(context),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: chrome.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  expanded: expanded,
                  child: InkWell(
                    onTap: onToggle,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          12,
                          4,
                          4,
                          4,
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.tune_rounded, color: chrome.ink),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                expanded ? collapseHeaderLabel ?? title : title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: chrome.ink,
                                ),
                              ),
                            ),
                            Icon(
                              expanded ? Icons.expand_less : Icons.expand_more,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (onClear != null)
                TextButton(onPressed: onClear, child: Text(clearLabel)),
              if (showRefresh)
                IconButton(
                  tooltip: MaterialLocalizations.of(
                    context,
                  ).refreshIndicatorSemanticLabel,
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_rounded),
                ),
            ],
          ),
          if (!expanded && activeFilters.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: SingleChildScrollView(
                primary: false,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  spacing: 6,
                  children: [
                    for (final filter in activeFilters)
                      InputChip(
                        label: Tooltip(
                          message: filter.label,
                          excludeFromSemantics: true,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 175),
                            child: Text(
                              filter.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        labelStyle: TextStyle(color: chrome.selectedInk),
                        backgroundColor: chrome.selected,
                        deleteIconColor: chrome.selectedInk,
                        deleteButtonTooltipMessage:
                            '${loc.clear}: ${filter.label}',
                        onDeleted: filter.remove,
                      ),
                  ],
                ),
              ),
            ),
          if (expanded)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: maxFilterHeight - (showCollapseAction ? 56 : 0),
              ),
              child: WidgetsSearchScroll(child: buildFilters(context)),
            ),
          if (expanded && showCollapseAction)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.tonalIcon(
                  onPressed: onToggle,
                  icon: const Icon(Icons.expand_less),
                  label: Text(
                    collapseLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
