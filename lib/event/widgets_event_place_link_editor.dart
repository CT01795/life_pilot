import 'package:flutter/material.dart';
import 'package:life_pilot/event/controller_event_place_link_draft.dart';
import 'package:life_pilot/event/model_event_place_link.dart';
import 'package:life_pilot/event/widgets_event_country_dropdown.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_speech_input_field.dart';

class EventPlaceLinkEditor extends StatelessWidget {
  const EventPlaceLinkEditor({super.key, required this.draft});

  final EventPlaceLinkDraft draft;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final ink = DashboardNotebookTone.clay.accent(context);
    final linkInk = DashboardNotebookTone.lilac.accent(context);
    final country = draft.controllerFor(EventFields.country);
    final city = draft.controllerFor(EventFields.city);
    final location = draft.controllerFor(EventFields.location);
    final link = draft.controllerFor(EventFields.masterUrl);

    Widget field(String key, String label, {String? error}) =>
        WidgetsSpeechInputField(
          field: draft.keyFor(key),
          label: label,
          textController: draft.controllerFor(key),
          speechController: draft.speech,
          errorText: error,
          onChanged: (value) => draft.change(key, value),
        );

    return ListenableBuilder(
      listenable: Listenable.merge([country, city, location, link]),
      builder: (context, _) {
        final summary = EventPlaceLinkSummary(
          city: city.text,
          location: location.text,
          link: link.text,
        );
        final hasDetails = summary.address.isNotEmpty || summary.hasLink;
        return Material(
          color: notebookPaper(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: ink.withValues(alpha: .25)),
          ),
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            key: ValueKey(draft.keyFor('event-place-link')),
            shape: const Border(),
            collapsedShape: const Border(),
            tilePadding: const EdgeInsets.symmetric(horizontal: 12),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            leading: Icon(
              hasDetails
                  ? Icons.place_outlined
                  : Icons.add_location_alt_outlined,
              color: ink,
            ),
            title: Text(
              hasDetails ? loc.eventPlaceLink : loc.eventPlaceLinkAdd,
            ),
            subtitle: hasDetails
                ? Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (summary.address.isNotEmpty)
                          Text(
                            summary.address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (summary.hasLink)
                          Row(
                            children: [
                              ExcludeSemantics(
                                child: Icon(
                                  Icons.link_rounded,
                                  size: 16,
                                  color: linkInk,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  summary.linkHost ?? loc.eventPlaceLinkSet,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  )
                : null,
            children: [
              _PlaceLinkSection(
                color: ink,
                icon: Icons.place_outlined,
                title: loc.location,
                children: [
                  WidgetsEventCountryDropdown(
                    label: loc.country,
                    value: country.text,
                    onChanged: (value) =>
                        draft.change(EventFields.country, value),
                  ),
                  field(EventFields.city, loc.city),
                  field(EventFields.location, loc.location),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed:
                          city.text.isNotEmpty || location.text.isNotEmpty
                          ? draft.clearAddress
                          : null,
                      child: Text(loc.eventPlaceLinkClearAddress),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _PlaceLinkSection(
                color: linkInk,
                icon: Icons.link_rounded,
                title: loc.masterUrl,
                children: [
                  field(
                    EventFields.masterUrl,
                    loc.masterUrl,
                    error: summary.linkUnrecognized
                        ? loc.eventPlaceLinkUnrecognized
                        : null,
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: link.text.isNotEmpty ? draft.clearLink : null,
                      child: Text(loc.eventPlaceLinkClearLink),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PlaceLinkSection extends StatelessWidget {
  const _PlaceLinkSection({
    required this.color,
    required this.icon,
    required this.title,
    required this.children,
  });

  final Color color;
  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(child: Icon(icon, color: color, size: 17)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    ),
  );
}
