import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/recommendation_moderation.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/controller_event_ui.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:provider/provider.dart';

Widget widgetsEventTrailing({
  required BuildContext context,
  required ControllerAuth auth,
  required ControllerEvent controllerEvent,
  required EventItem event,
}) {
  final loc = AppLocalizations.of(context)!;
  final table = controllerEvent.fromTableName;
  final isRecommendation =
      table == TableNames.recommendEvents ||
      table == TableNames.recommendPlaces;
  return Transform.scale(
    scale: 1.2,
    child: Row(
      mainAxisSize: MainAxisSize.min, // 避免 unbounded 爆錯
      children: [
        if (!auth.isAnonymous &&
            controllerEvent.fromTableName != TableNames.memoryTrace)
          Selector<ControllerEvent, bool>(
            selector: (_, c) => c.isEventSelected(event.id),
            builder: (_, isSelected, _) {
              return Tooltip(
                message: loc.addToCalendarHint,
                child: Checkbox(
                  value: isSelected,
                  onChanged: (value) => onMemoryCheckboxChanged(
                    context: context,
                    controller: controllerEvent,
                    value: value,
                    event: event,
                    loc: loc,
                  ),
                ),
              );
            },
          ),
        if (auth.currentAccount == event.account ||
            (isRecommendation && auth.isSysAdmin))
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: loc.edit,
            onPressed: () => onEditPressed(
              context: context,
              controller: controllerEvent,
              event: event,
            ),
          ),
        Selector<ControllerEvent, bool>(
          selector: (_, c) {
            return c.findEventById(event.id)?.isApproved ?? event.isApproved;
          },
          builder: (_, isApproved, _) {
            if (controllerEvent.fromTableName != TableNames.memoryTrace &&
                !isApproved &&
                auth.isSysAdmin) {
              return IconButton(
                icon: const Icon(Icons.task_alt),
                tooltip: loc.review,
                onPressed: () async {
                  try {
                    await controllerEvent.approveEvent(event: event);
                  } on PostgrestException catch (error) {
                    if (!context.mounted) return;
                    if (error.message ==
                        'recommendation_report_requires_review') {
                      await Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) =>
                              const RecommendationModerationPage(reports: true),
                        ),
                      );
                      if (context.mounted) {
                        await controllerEvent.loadEvents(force: true);
                      }
                    } else {
                      AppNavigator.showErrorBar(
                        error.message == 'recommendation_posting_suspended'
                            ? loc.recommendationPostingSuspended
                            : error.message ==
                                  'recommendation_reuse_approval_required'
                            ? loc.recommendationReuseApprovalRequired
                            : loc.recommendationModerationFailed,
                      );
                    }
                  }
                },
              );
            }
            return const SizedBox.shrink();
          },
        ),
        Gaps.w24,
      ],
    ),
  );
}
