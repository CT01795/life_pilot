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
    final cityStyle = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      foregroundColor: selectedCities.isEmpty ? chrome.ink : chrome.selectedInk,
      backgroundColor: selectedCities.isEmpty ? null : chrome.selected,
    );
    return OutlinedButton(
      style: cityStyle,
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.city,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: selectedCities.isEmpty
                        ? chrome.mutedInk
                        : chrome.selectedInk,
                  ),
                ),
                Text(
                  selectedCities.isEmpty
                      ? loc.allCities
                      : selectedCities.join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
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
  final _search = TextEditingController();
  String _query = '';
  late final _draft = {...widget.selectedCities};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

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
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          loc.eventCitiesSelectionHint,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: chrome.mutedInk),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _search,
                        onChanged: (value) => setState(() => _query = value),
                        decoration: InputDecoration(
                          labelText: loc.recommendationCitySearch,
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: loc.clear,
                                  onPressed: () {
                                    _search.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(Icons.clear),
                                ),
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
              if (_draft.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SingleChildScrollView(
                    key: const ValueKey('selected-city-draft'),
                    primary: false,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      spacing: 6,
                      children: [
                        for (final city in _draft)
                          InputChip(
                            key: ValueKey(('draft-city', city)),
                            label: Text(city),
                            labelStyle: TextStyle(color: chrome.selectedInk),
                            backgroundColor: chrome.selected,
                            deleteIconColor: chrome.selectedInk,
                            deleteButtonTooltipMessage: '${loc.clear}: $city',
                            onDeleted: () =>
                                setState(() => _draft.remove(city)),
                          ),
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
                    child: Text(
                      _draft.isEmpty
                          ? loc.applyEventCities
                          : loc.applySelectedEventCities(_draft.length),
                    ),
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
