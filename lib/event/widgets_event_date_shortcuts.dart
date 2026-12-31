import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_search_filter.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

class WidgetsEventDateShortcuts extends StatelessWidget {
  const WidgetsEventDateShortcuts({
    super.key,
    required this.start,
    required this.end,
    required this.customExpanded,
    required this.onToggleCustom,
    required this.onChanged,
  });

  final DateTime? start, end;
  final bool customExpanded;
  final VoidCallback onToggleCustom;
  final void Function(DateTime?, DateTime?) onChanged;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final dates = MaterialLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Wrap(
        spacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ChoiceChip(
            label: Text(loc.recommendationAnyDate),
            selected: start == null && end == null,
            onSelected: (_) => onChanged(null, null),
          ),
          for (final preset in EventDateShortcut.values)
            ChoiceChip(
              label: Text(
                preset == EventDateShortcut.today
                    ? loc.today
                    : loc.weekendEvent,
              ),
              selected: (start, end) == preset.dates(now),
              onSelected: (_) {
                final (from, through) = preset.dates(DateTime.now());
                onChanged(from, through);
              },
            ),
          FilterChip(
            label: Text(loc.recommendationCustomDates),
            selected: customExpanded,
            onSelected: (_) => onToggleCustom(),
          ),
          if (start != null || end != null)
            Text([?start, ?end].map(dates.formatCompactDate).join(' – ')),
        ],
      ),
    );
  }
}
