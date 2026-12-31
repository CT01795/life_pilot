import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_regions.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class WidgetsEventCityPickerButton extends StatelessWidget {
  const WidgetsEventCityPickerButton({
    super.key,
    required this.selectedCity,
    required this.cities,
    required this.captureScope,
    required this.onChanged,
  });

  final String? selectedCity;
  final Iterable<String> cities;
  final RouteViewScope Function() captureScope;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final chrome = NotebookChrome.of(context);
    final loc = AppLocalizations.of(context)!;
    return OutlinedButton(
      style: selectedCity == null
          ? null
          : OutlinedButton.styleFrom(
              foregroundColor: chrome.selectedInk,
              backgroundColor: chrome.selected,
            ),
      onPressed: () => pickRecommendationCity(
        context: context,
        sourceScope: inheritRouteViewScope(context, captureScope()),
        selectedCity: selectedCity,
        cities: {?selectedCity, ...cities}.toList(),
        onChanged: onChanged,
      ),
      child: Row(
        children: [
          const Icon(Icons.place_outlined),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              selectedCity ?? loc.allCities,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.expand_more),
        ],
      ),
    );
  }
}

Future<void> pickRecommendationCity({
  required BuildContext context,
  required RouteViewScope sourceScope,
  required String? selectedCity,
  required List<String> cities,
  required ValueChanged<String?> onChanged,
}) => runWithSourceRouteScope(context, sourceScope, (scope) async {
  final choice = await showProtectedDialog<({String? city})>(
    context: context,
    scope: scope,
    builder: (_) => _CityPicker(cities: cities, selectedCity: selectedCity),
  );
  if (scope.isCurrent() && choice != null && choice.city != selectedCity) {
    onChanged(choice.city);
  }
});

class _CityPicker extends StatefulWidget {
  const _CityPicker({required this.cities, required this.selectedCity});

  final List<String> cities;
  final String? selectedCity;

  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    final matching = matchingEventRegions(widget.cities, _query);

    Widget option(String? city) {
      final selected = city == widget.selectedCity;
      return ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        selected: selected,
        selectedTileColor: chrome.selected,
        selectedColor: chrome.selectedInk,
        leading: Icon(
          city == null ? Icons.public_rounded : Icons.place_outlined,
        ),
        title: Text(city ?? loc.allCities),
        trailing: selected ? const Icon(Icons.check_rounded) : null,
        onTap: () => Navigator.of(context).pop((city: city)),
      );
    }

    return Dialog(
      backgroundColor: notebookPaper(context),
      surfaceTintColor: Colors.transparent,
      child: SizedBox(
        width: 400,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 440),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
    );
  }
}
