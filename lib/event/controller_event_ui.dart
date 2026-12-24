import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/widgets_schedule_datetime_dialog.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/event_delete_exception.dart';
import 'package:life_pilot/event/page_event_add.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/event/widgets_event_deletion.dart';
import 'package:provider/provider.dart';

Future<void> onEditPressed({
  required BuildContext context,
  required ControllerEvent controller,
  required EventItem event,
}) async {
  final updatedEvent = await Navigator.push<EventItem?>(
    context,
    MaterialPageRoute(
      builder: (_) => PageEventAdd(
        controllerEvent: controller,
        existingEvent: event.copyWith(),
      ),
    ),
  );
  if (updatedEvent == null || !context.mounted) return;

  await controller.onEditEvent(event: event, updatedEvent: updatedEvent);
  if (!context.mounted) return;

  if (Navigator.of(context).canPop()) {
    Navigator.of(context).pop(); // 只有確定更新才關閉外層 dialog
  }
}

Future<void> onDeletePressed({
  required BuildContext context,
  required ControllerEvent controller,
  required EventItem event,
  required RouteViewScope scope,
  bool closeSource = true,
}) async {
  if (!context.mounted || !scope.isCurrent()) return;
  final loc = AppLocalizations.of(context)!;
  final sourceRoute = ModalRoute.of(context);
  if (!controller.canDelete(
    account: event.account ?? '',
    isApproved: event.isApproved,
  )) {
    if (event.isApproved) {
      AppNavigator.showErrorBar(loc.publishedContentDeleteAdminOnly);
    }
    return;
  }

  final deleted = await runEventDeletionWithResult(
    context,
    name: event.name,
    date: event.startDate,
    endDate: event.endDate,
    scope: scope,
    remove: () => controller.deleteEvent(event),
    explainError: (error) => error is! EventDeleteException
        ? null
        : switch (error.error) {
            EventDeleteError.published => loc.publishedContentDeleteAdminOnly,
            EventDeleteError.previouslyPublished =>
              loc.previouslyPublishedContentDeleteAdminOnly,
          },
  );
  if (!closeSource ||
      !deleted ||
      !context.mounted ||
      !scope.isCurrent() ||
      sourceRoute?.isCurrent != true) {
    return;
  }
  await sourceRoute?.navigator?.maybePop(true);
}

Future<void> onMemoryCheckboxChanged({
  required BuildContext context,
  required ControllerEvent controller,
  required bool? value,
  required EventItem event,
  required AppLocalizations loc,
}) async {
  final session = controller.captureDataScope();
  bool current() => context.mounted && session();
  if (!current()) return;
  final tmpValue = value ?? false;

  // 取消選擇直接 toggle
  if (!tmpValue) {
    controller.toggleEventSelection(event.id, false);
    return;
  }

  // 判斷是否已經存在
  var isAlreadyAdded = false;
  if (controller.fromTableName == TableNames.recommendPlaces) {
    controller.toggleEventSelection(event.id, true);
  } else {
    isAlreadyAdded = await controller.handleEventCheckboxIsAlreadyAdd(event);
  }

  if (!current()) return;
  final scope = (changes: controller.auth, isCurrent: current);
  final schedule = await chooseRecommendationSchedule(
    context: context,
    title: event.name,
    sourceDate: event.startDate,
    sourceTime: event.startTime,
    description: isAlreadyAdded ? loc.scheduleDuplicateConfirmation : null,
    scope: scope,
  );
  if (!current()) return;

  if (schedule != null) {
    final scheduledEvent = event.copyWith(
      newStartDate: schedule.date,
      newStartTime: schedule.time,
    );
    // Calendar items created from recommendations are always single-day.
    scheduledEvent.endDate = null;
    if (isAlreadyAdded) {
      // A duplicate add uses the date/time explicitly chosen in this dialog.
      // Do not let an older sub-event silently replace that selection.
      scheduledEvent.subEvents = [];
    }
    if (controller.fromTableName == TableNames.recommendPlaces) {
      isAlreadyAdded = await controller.handleEventCheckboxIsAlreadyAdd(
        scheduledEvent,
      );
      if (!current()) return;
      if (isAlreadyAdded) {
        final confirmed = await showConfirmationDialog(
          context: context,
          scope: scope,
          content: loc.scheduleDuplicateConfirmation,
          confirmText: loc.add,
          cancelText: loc.cancel,
        );
        if (!current()) return;
        if (!confirmed) {
          controller.toggleEventSelection(event.id, false);
          return;
        }
      }
    }
    final addedEvent = await controller.handleEventCheckboxTransfer(
      tmpValue,
      isAlreadyAdded,
      scheduledEvent,
    );
    if (!current()) return;
    if (addedEvent != null && context.mounted) {
      context.read<ControllerCalendar>().invalidateEventCache(
        startDate: addedEvent.startDate,
        endDate: addedEvent.endDate,
      );
    }
    AppNavigator.showSnackBar(loc.eventAddOk);
  } else {
    controller.toggleEventSelection(event.id, false);
  }
}
