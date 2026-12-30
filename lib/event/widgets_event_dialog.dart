import 'package:flutter/material.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_card.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:provider/provider.dart';

class WidgetsEventDialog extends StatelessWidget {
  final ControllerEvent controllerEvent;
  final EventViewModel eventViewModel;
  final String tableName;
  const WidgetsEventDialog({
    super.key,
    required this.controllerEvent,
    required this.eventViewModel,
    required this.tableName,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final attraction = tableName == TableNames.recommendPlaces;
    final tone = attraction
        ? DashboardNotebookTone.sage
        : DashboardNotebookTone.clay;
    return Dialog(
      backgroundColor: notebookPaper(context),
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 760,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: ChangeNotifierProvider<ControllerEvent>.value(
          value: controllerEvent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: tone.paperTint(context),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          attraction ? loc.recommendPlaces : loc.recommendEvent,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: tone.accent(context),
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        tooltip: loc.close,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: WidgetsEventCard(
                    controllerEvent: controllerEvent,
                    eventViewModel: eventViewModel,
                    tableName: tableName,
                    recommendationDetail: true,
                    onOpenLink: () =>
                        controllerEvent.onOpenLink(eventViewModel),
                    onOpenMap: () => controllerEvent.onOpenMap(eventViewModel),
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
