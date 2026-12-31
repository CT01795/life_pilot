import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_regions.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_search_scroll.dart';

class WidgetsEventCityPickerButton extends StatelessWidget {
  const WidgetsEventCityPickerButton({
    super.key,
    required this.selectedCities,
    required this.cities,
    required this.captureScope,
    required this.onChanged,
  });

  final Set<String> selectedCities;
  final Iterable<String> cities;
  final RouteViewScope Function() captureScope;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    final chrome = NotebookChrome.of(context);
    final loc = AppLocalizations.of(context)!;
    return OutlinedButton(
      style: selectedCities.isEmpty
          ? null
          : OutlinedButton.styleFrom(
              foregroundColor: chrome.selectedInk,
              backgroundColor: chrome.selected,
            ),
      onPressed: () => pickEventCities(
        context: context,
        sourceScope: inheritRouteViewScope(context, captureScope()),
        selectedCities: selectedCities,
        cities: {...selectedCities, ...cities}.toList(),
        onChanged: onChanged,
      ),
      child: Row(
        children: [
          const Icon(Icons.place_outlined),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              selectedCities.isEmpty
                  ? loc.allCities
                  : selectedCities.join(' · '),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.expand_more),
        ],
      ),
    );
  }
}

Future<void> pickEventCities({
  required BuildContext context,
  required RouteViewScope sourceScope,
  required Set<String> selectedCities,
  required List<String> cities,
  required ValueChanged<Set<String>> onChanged,
}) => runWithSourceRouteScope(context, sourceScope, (scope) async {
  final choice = await showProtectedDialog<Set<String>>(
    context: context,
    scope: scope,
    builder: (_) => _CityPicker(cities: cities, selectedCities: selectedCities),
  );
  if (scope.isCurrent() &&
      choice != null &&
      (choice.length != selectedCities.length ||
          !selectedCities.containsAll(choice))) {
    onChanged(Set.unmodifiable(choice));
  }
});

class _CityPicker extends StatefulWidget {
  const _CityPicker({required this.cities, required this.selectedCities});

  final List<String> cities;
  final Set<String> selectedCities;

  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  String _query = '';
  late final _draft = {...widget.selectedCities};

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    final matching = matchingEventRegions(widget.cities, _query);

    Widget option(String? city) {
      final selected = city == null ? _draft.isEmpty : _draft.contains(city);
      return CheckboxListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        selected: selected,
        selectedTileColor: chrome.selected,
        value: selected,
        title: Text(city ?? loc.allCities),
        onChanged: (checked) => setState(() {
          if (city == null) {
            _draft.clear();
          } else if (checked == true) {
            _draft.add(city);
          } else {
            _draft.remove(city);
          }
        }),
      );
    }

    return Dialog(
      backgroundColor: notebookPaper(context),
      surfaceTintColor: Colors.transparent,
      child: SizedBox(
        width: 400,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: WidgetsSearchScroll(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              loc.selectCity,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          IconButton(
                            tooltip: loc.cancel,
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        onChanged: (value) => setState(() => _query = value),
                        decoration: InputDecoration(
                          labelText: loc.recommendationCitySearch,
                          prefixIcon: const Icon(Icons.search),
                        ),
                      ),
                      const SizedBox(height: 8),
                      option(null),
                      if (matching.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            loc.recommendationNoMatchingCities,
                            style: TextStyle(color: chrome.mutedInk),
                          ),
                        ),
                      for (final city in matching) option(city),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () =>
                        Navigator.of(context).pop(Set<String>.of(_draft)),
                    child: Text(loc.applyEventCities),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
