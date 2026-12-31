import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/event/widgets_recommendation_city_picker.dart';
import 'package:life_pilot/event/widgets_event_date_shortcuts.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/model_memory_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_collapsible_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class WidgetsMemorySearchPanel extends StatefulWidget {
  const WidgetsMemorySearchPanel({
    super.key,
    required this.state,
    required this.onToggle,
    required this.selectedCities,
    required this.cities,
    required this.onSelectedCities,
    required this.onClear,
    required this.maxFilterHeight,
  });

  final MemorySearchPanel state;
  final VoidCallback onToggle;
  final Set<String> selectedCities;
  final Iterable<String> cities;
  final ValueChanged<Set<String>> onSelectedCities;
  final VoidCallback onClear;
  final double maxFilterHeight;

  @override
  State<WidgetsMemorySearchPanel> createState() =>
      _WidgetsMemorySearchPanelState();
}

class _WidgetsMemorySearchPanelState extends State<WidgetsMemorySearchPanel> {
  final _customDates = ValueNotifier(false);
  final _keywordFocus = FocusNode();

  @override
  void dispose() {
    _keywordFocus.dispose();
    _customDates.dispose();
    super.dispose();
  }

  RouteViewScope _captureCustomDateScope() {
    final parent = widget.state.captureDateScope();
    return (
      changes: Listenable.merge([parent.changes, _customDates]),
      isCurrent: () => mounted && _customDates.value && parent.isCurrent(),
    );
  }

  void _editDates() {
    _customDates.value = true;
    if (!widget.state.visible) widget.onToggle();
  }

  void _openKeywords() {
    final scope = widget.state.captureBrowseScope();
    if (!widget.state.visible) widget.onToggle();
    focusEventSearchKeywords(
      _keywordFocus,
      isCurrent: () => mounted && widget.state.visible && scope.isCurrent(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final loc = AppLocalizations.of(context)!;
    final dates = DateFormat.yMMMd(loc.localeName);
    final filter = state.filter;
    final activeFilters = <SearchFilterChip>[
      if (filter.startDate case final date?)
        SearchFilterChip(
          label: '${loc.startDate} · ${dates.format(date)}',
          remove: () => state.updateStart(null),
          edit: _editDates,
        ),
      if (filter.endDate case final date?)
        SearchFilterChip(
          label: '${loc.endDate} · ${dates.format(date)}',
          remove: () => state.updateEnd(null),
          edit: _editDates,
        ),
      for (final city in widget.selectedCities)
        SearchFilterChip(
          label: city,
          remove: () =>
              widget.onSelectedCities({...widget.selectedCities}..remove(city)),
          edit: () => pickEventCities(
            context: context,
            sourceScope: inheritRouteViewScope(
              context,
              state.captureBrowseScope(),
            ),
            selectedCities: widget.selectedCities,
            cities: {...widget.selectedCities, ...widget.cities}.toList(),
            onChanged: widget.onSelectedCities,
          ),
        ),
      if (filter.keywords.isNotEmpty)
        SearchFilterChip(
          label: filter.keywords,
          remove: () => state.submitKeywords(null),
          edit: _openKeywords,
        ),
    ];
    return ValueListenableBuilder(
      valueListenable: state.text,
      builder: (_, value, _) => WidgetsCollapsibleSearchPanel(
        title: loc.recommendationSearchAndFilters,
        activeFilters: activeFilters,
        expanded: state.visible,
        onKeywordSearch: filter.keywords.isEmpty ? _openKeywords : null,
        onToggle: () {
          if (state.visible) FocusScope.of(context).unfocus();
          widget.onToggle();
        },
        maxFilterHeight: widget.maxFilterHeight,
        clearLabel: loc.recommendationClearDiscovery,
        collapseHeaderLabel: loc.recommendationCollapseFilters,
        collapseLabel: loc.recommendationViewResults,
        onClear: activeFilters.isNotEmpty || value.text.isNotEmpty
            ? widget.onClear
            : null,
        buildFilters: (_) => ValueListenableBuilder(
          valueListenable: _customDates,
          builder: (_, custom, _) => Column(
            children: [
              WidgetsEventDateShortcuts(
                start: filter.startDate,
                end: filter.endDate,
                customExpanded: custom,
                onToggleCustom: () => _customDates.value = !custom,
                onChanged: state.updateRange,
              ),
              buildEventSearchPanel(
                loc: loc,
                captureDateScope: _captureCustomDateScope,
                filter: filter,
                textController: state.text,
                keywordFocus: _keywordFocus,
                showDate: custom,
                compactDates: true,
                beforeKeywords: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: WidgetsEventCityPickerButton(
                    selectedCities: widget.selectedCities,
                    cities: widget.cities,
                    captureScope: state.captureDateScope,
                    onChanged: widget.onSelectedCities,
                  ),
                ),
                onChanged: state.changeKeywords,
                onSubmitted: (keyword) {
                  state.submitKeywords(keyword);
                  if (keyword != null) {
                    FocusScope.of(context).unfocus();
                    widget.onToggle();
                  }
                },
                onRemoveTag: state.removeTag,
                onStart: state.updateStart,
                onEnd: state.updateEnd,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
