import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_search_filter.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_adaptive_button.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// The text field is mounted only after the collapsed panel opens.
void focusEventSearchKeywords(
  FocusNode focus, {
  required bool Function() isCurrent,
}) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!isCurrent()) return;
    final context = focus.context;
    if (context == null || !context.mounted) return;
    Scrollable.ensureVisible(
      context,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
    focus.requestFocus();
  });
}

Widget buildEventSearchPanel({
  required AppLocalizations loc,
  required RouteViewScope Function() captureDateScope,
  required SearchFilter filter,
  required TextEditingController textController,
  FocusNode? keywordFocus,
  required bool showDate,
  bool compactDates = false,
  Widget? beforeKeywords,
  required ValueChanged<String> onChanged,
  required ValueChanged<String?> onSubmitted,
  required ValueChanged<String> onRemoveTag,
  required ValueChanged<DateTime?> onStart,
  required ValueChanged<DateTime?> onEnd,
}) {
  final keywordsLast = beforeKeywords != null;
  final keywords = [
    ValueListenableBuilder<TextEditingValue>(
      valueListenable: textController,
      builder: (context, value, _) {
        final chrome = NotebookChrome.of(context);
        final outline = OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: BorderSide(color: chrome.line),
        );
        return TextField(
          controller: textController,
          focusNode: keywordFocus,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: loc.keywords,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            hintText: loc.searchKeywords,
            hintStyle: TextStyle(color: chrome.mutedInk),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
            prefixIcon: Icon(Icons.search_rounded, color: chrome.mutedInk),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    tooltip: loc.clear,
                    onPressed: () => onSubmitted(null),
                  ),
            border: outline,
            enabledBorder: outline,
            focusedBorder: outline.copyWith(
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 2,
              ),
            ),
          ),
          onChanged: (text) => onChanged(text.trim()),
          onSubmitted: (text) => onSubmitted(text.trim()),
        );
      },
    ),
    if (filter.tags.isNotEmpty) ...[
      Gaps.h8,
      Align(
        alignment: AlignmentDirectional.topStart,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: filter.tags.map((tag) {
            return Chip(
              label: WidgetsSearchChipLabel(tag),
              onDeleted: () => onRemoveTag(tag),
              deleteIcon: const Icon(Icons.close, size: 18),
              deleteButtonTooltipMessage: loc.clear,
            );
          }).toList(),
        ),
      ),
    ],
  ];
  return Padding(
    padding: Insets.all12,
    child: Column(
      children: [
        if (!keywordsLast) ...keywords,
        if (showDate) ...[
          if (!keywordsLast) Gaps.h8,
          LayoutBuilder(
            builder: (context, constraints) {
              final startDate = _SearchDateButton(
                date: filter.startDate,
                label: loc.startDate,
                onDateChanged: onStart,
                captureScope: captureDateScope,
                showDateLabel: compactDates,
              );
              final endDate = _SearchDateButton(
                date: filter.endDate,
                label: loc.endDate,
                onDateChanged: onEnd,
                captureScope: captureDateScope,
                showDateLabel: compactDates,
              );
              if (constraints.maxWidth < (compactDates ? 400 : 520)) {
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
        ?beforeKeywords,
        if (keywordsLast) ...[Gaps.h8, ...keywords],
      ],
    ),
  );
}

/// Material chips default their labels to one line.
class WidgetsSearchChipLabel extends StatelessWidget {
  const WidgetsSearchChipLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => DefaultTextStyle(
    style: DefaultTextStyle.of(context).style,
    child: Text(label, softWrap: true),
  );
}

class _SearchDateButton extends StatelessWidget {
  const _SearchDateButton({
    required this.date,
    required this.label,
    required this.onDateChanged,
    required this.captureScope,
    required this.showDateLabel,
  });

  final DateTime? date;
  final String label;
  final ValueChanged<DateTime?> onDateChanged;
  final RouteViewScope Function() captureScope;
  final bool showDateLabel;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: ElevatedButton.icon(
          icon: const Icon(Icons.date_range),
          label: AdaptiveButtonLabel(
            date == null
                ? label
                : [
                    if (showDateLabel) label,
                    date!.formatDateString(passYear: true, formatShow: true),
                  ].join(' · '),
          ),
          onPressed: () async {
            final scope = captureScope();
            final picked = await showScopedDatePicker(
              context: context,
              initialDate: date ?? DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
              scope: scope,
            );
            if (!context.mounted ||
                !scope.isCurrent() ||
                picked == null ||
                DateUtils.isSameDay(picked, date)) {
              return;
            }
            onDateChanged(picked);
          },
        ),
      ),
      if (date != null)
        IconButton(
          icon: const Icon(Icons.clear),
          tooltip: AppLocalizations.of(context)!.dateClear,
          onPressed: () {
            if (captureScope().isCurrent()) onDateChanged(null);
          },
        ),
    ],
  );
}
