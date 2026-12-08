import 'package:flutter/material.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/model_search_filter.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/widgets_date_button.dart';

Widget widgetsSearchPanel({
  required ControllerEvent controllerEvent,
  required AppLocalizations loc,
  required BuildContext context,
  required bool showDate,
}) {
  return buildEventSearchPanel(
    context: context,
    loc: loc,
    filter: controllerEvent.modelEvent.searchFilter,
    textController: controllerEvent.searchController,
    showDate: showDate,
    onChanged: controllerEvent.updateKeywordsDebounced,
    onSubmitted: controllerEvent.updateKeywords,
    onRemoveTag: controllerEvent.removeKeywordTag,
    onStart: controllerEvent.updateStartDate,
    onEnd: controllerEvent.updateEndDate,
  );
}

Widget buildEventSearchPanel({
  required BuildContext context,
  required AppLocalizations loc,
  required SearchFilter filter,
  required TextEditingController textController,
  required bool showDate,
  required ValueChanged<String> onChanged,
  required ValueChanged<String?> onSubmitted,
  required ValueChanged<String> onRemoveTag,
  required ValueChanged<DateTime?> onStart,
  required ValueChanged<DateTime?> onEnd,
}) {
  return Padding(
    padding: Insets.all12,
    child: Column(
      children: [
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: textController,
          builder: (context, value, _) => TextField(
            controller: textController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: loc.searchKeywords,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: value.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: loc.clear,
                      onPressed: () => onSubmitted(null),
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onChanged: (text) => onChanged(text.trim()),
            onSubmitted: (text) => onSubmitted(text.trim()),
          ),
        ),
        if (filter.tags.isNotEmpty) ...[
          Gaps.h8,
          Align(
            alignment: Alignment.topLeft, // 整個 Wrap 靠左上對齊
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: filter.tags.map((tag) {
                return Chip(
                  label: Text(tag),
                  onDeleted: () => onRemoveTag(tag),
                  deleteIcon: const Icon(Icons.close, size: 18),
                  deleteButtonTooltipMessage: loc.clear,
                );
              }).toList(),
            ),
          ),
        ],
        if (showDate) ...[
          Gaps.h8,
          LayoutBuilder(
            builder: (context, constraints) {
              final startDate = widgetsDateButton(
                context: context,
                date: filter.startDate,
                label: loc.startDate,
                icon: Icons.date_range,
                onDateChanged: onStart,
                loc: loc,
              );
              final endDate = widgetsDateButton(
                context: context,
                date: filter.endDate,
                label: loc.endDate,
                icon: Icons.date_range,
                onDateChanged: onEnd,
                loc: loc,
              );
              if (constraints.maxWidth < 520) {
                return Column(children: [startDate, Gaps.h8, endDate]);
              }
              return Row(
                children: [
                  Expanded(child: startDate),
                  Gaps.w16,
                  Expanded(child: endDate),
                ],
              );
            },
          ),
        ],
      ],
    ),
  );
}
