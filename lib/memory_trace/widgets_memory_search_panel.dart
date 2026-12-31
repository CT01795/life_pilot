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
    required this.selectedCity,
    required this.cities,
    required this.onSelectedCity,
    required this.onClear,
    required this.maxFilterHeight,
  });

  final MemorySearchPanel state;
  final VoidCallback onToggle;
  final String? selectedCity;
  final Iterable<String> cities;
  final ValueChanged<String?> onSelectedCity;
  final VoidCallback onClear;
  final double maxFilterHeight;

  @override
  State<WidgetsMemorySearchPanel> createState() =>
      _WidgetsMemorySearchPanelState();
}

class _WidgetsMemorySearchPanelState extends State<WidgetsMemorySearchPanel> {
  final _customDates = ValueNotifier(false);

  @override
  void dispose() {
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

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final loc = AppLocalizations.of(context)!;
    final dates = DateFormat.yMMMd(loc.localeName);
    final filter = state.filter;
    final summary = [
      if (filter.startDate case final date?)
        '${loc.startDate} · ${dates.format(date)}',
      if (filter.endDate case final date?)
        '${loc.endDate} · ${dates.format(date)}',
      ?widget.selectedCity,
      if (filter.keywords.isNotEmpty) filter.keywords,
    ];
    return ValueListenableBuilder(
      valueListenable: state.text,
      builder: (_, value, _) => WidgetsCollapsibleSearchPanel(
        title: loc.recommendationSearchAndFilters,
        summary: summary.join(' · '),
        expanded: state.visible,
        onToggle: () {
          if (state.visible) FocusScope.of(context).unfocus();
          widget.onToggle();
        },
        maxFilterHeight: widget.maxFilterHeight,
        clearLabel: loc.recommendationClearDiscovery,
        collapseLabel: loc.recommendationViewResults,
        onClear: summary.isNotEmpty || value.text.isNotEmpty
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
                showDate: custom,
                compactDates: true,
                beforeKeywords: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: WidgetsEventCityPickerButton(
                    selectedCity: widget.selectedCity,
                    cities: widget.cities,
                    captureScope: state.captureDateScope,
                    onChanged: widget.onSelectedCity,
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
