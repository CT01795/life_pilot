import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/event/model_event_regions.dart';
import 'package:life_pilot/event/widgets_event_map.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// Displays counts from the existing memory snapshot, never reads records.
class WidgetsMemoryCityMap extends StatelessWidget {
  const WidgetsMemoryCityMap({
    super.key,
    required this.counts,
    required this.total,
    required this.selectedCity,
    required this.onSelectedCity,
    this.onClear,
  });

  final Map<String, int> counts;
  final int total;
  final String? selectedCity;
  final ValueChanged<String?> onSelectedCity;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final sage = DashboardNotebookTone.sage.accent(context);
    final clay = DashboardNotebookTone.clay.accent(context);
    final number = NumberFormat.decimalPattern(loc.localeName);
    final cities = counts.entries.where((entry) => entry.value > 0).toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    final groups = partitionEventRegionCounts(Map.fromEntries(cities));
    final map = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: AspectRatio(
          aspectRatio: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: sage.withValues(alpha: .09),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: WidgetsTaiwanRegionMap(
                counts: groups.mainland,
                markerBuilder: (entry) => Tooltip(
                  message:
                      '${entry.key} · ${loc.memoryCountForDay(entry.value)}',
                  child: Center(
                    child: Material(
                      color: notebookPaper(context),
                      elevation: 2,
                      shape: CircleBorder(side: BorderSide(color: clay)),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => onSelectedCity(entry.key),
                        child: SizedBox.square(
                          dimension: 34,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                number.format(entry.value),
                                style: TextStyle(
                                  color: clay,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    Widget cityRow(String? city, int count) {
      final selected = selectedCity == city;
      return ListTile(
        key: ValueKey(('memory-map-city', city)),
        selected: selected,
        selectedColor: sage,
        leading: Icon(
          city == null
              ? Icons.public_rounded
              : selected
              ? Icons.place_rounded
              : Icons.place_outlined,
          color: sage,
        ),
        title: Text(city ?? loc.allCities),
        subtitle: Text(loc.memoryCountForDay(count)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => onSelectedCity(city),
      );
    }

    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          loc.memoryMapCities,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (selectedCity != null) cityRow(null, total),
        if (cities.isEmpty) ...[
          const SizedBox(height: 8),
          Text(loc.memoryMapNoCities),
          if (onClear != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(onPressed: onClear, child: Text(loc.clear)),
            ),
        ],
        for (final city in cities) cityRow(city.key, city.value),
      ],
    );
    return SingleChildScrollView(
      key: const PageStorageKey('memory-city-map'),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: Card(
        color: notebookPaper(context),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: sage.withValues(alpha: .24)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: LayoutBuilder(
            builder: (_, constraints) => constraints.maxWidth >= 650
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: map),
                      const SizedBox(width: 20),
                      Expanded(child: list),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [map, const SizedBox(height: 16), list],
                  ),
          ),
        ),
      ),
    );
  }
}
