import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_pop_guard.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar_conflict_dialog.dart';
import 'package:life_pilot/calendar/widgets_calendar_repeat_dialog.dart';
import 'package:life_pilot/calendar/widgets_calendar_sub_event_timeline.dart';
import 'package:life_pilot/event/event_save_exception.dart';
import 'package:life_pilot/event/widgets_event_place_link_editor.dart';
import 'package:life_pilot/event/widgets_event_schedule_cards.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_speech_input_field.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_notebook_action_bar.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/subscription/widgets_quota_guidance.dart';

class PageCalendarAdd extends StatefulWidget {
  final ControllerCalendar? controllerCalendar;
  final String? offlineAccount;
  final Future<List<EventItem>> Function(DateTime)? loadOfflineEventsOfDay;
  final Future<EditorSaveResult> Function(EventItem, {required bool isNew})?
  saveOffline;
  final EventItem? existingEvent;
  final EventItem? templateEvent;
  final DateTime? initialDate;

  const PageCalendarAdd({
    super.key,
    required this.controllerCalendar,
    this.existingEvent,
    this.templateEvent,
    this.initialDate,
  }) : offlineAccount = null,
       loadOfflineEventsOfDay = null,
       saveOffline = null;

  const PageCalendarAdd.offline({
    super.key,
    required String this.offlineAccount,
    required Future<List<EventItem>> Function(DateTime)
    this.loadOfflineEventsOfDay,
    required Future<EditorSaveResult> Function(EventItem, {required bool isNew})
    this.saveOffline,
    this.existingEvent,
    this.templateEvent,
    this.initialDate,
  }) : controllerCalendar = null;

  @override
  State<PageCalendarAdd> createState() => _PageCalendarAddState();
}

class _PageCalendarAddState extends State<PageCalendarAdd> {
  late final ControllerPageCalendarAdd controllerAdd;
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _advanced = ExpansibleController();
  final _expandedSubHeader = GlobalKey();
  final _mainSchedule = GlobalKey();
  String? _expandedSubEventId;
  bool _isSaving = false;
  bool _hasUnsavedChanges = false;
  bool _allowPop = false;
  String? _saveFailure;

  @override
  void initState() {
    super.initState();
    controllerAdd =
        widget.controllerCalendar?.createAddController(
          existingEvent: widget.existingEvent,
          templateEvent: widget.templateEvent,
          initialDate: widget.initialDate,
        ) ??
        ControllerPageCalendarAdd(
          offlineAccount: widget.offlineAccount,
          tableName: TableNames.calendarEvents,
          existingEvent: widget.existingEvent,
          templateEvent: widget.templateEvent,
          initialDate: widget.initialDate,
        );
    controllerAdd.onContentChanged = _markUnsavedChanges;
  }

  @override
  void dispose() {
    controllerAdd.onContentChanged = null;
    _scrollController.dispose();
    _advanced.dispose();
    controllerAdd.dispose();
    super.dispose();
  }

  void _markUnsavedChanges() {
    controllerAdd.invalidateDraftConflictCheck();
    if (!mounted) return;
    final hasChanges = controllerAdd.hasDraftChanges;
    if (_hasUnsavedChanges == hasChanges && _saveFailure == null) return;
    setState(() {
      _hasUnsavedChanges = hasChanges;
      _saveFailure = null;
    });
  }

  Future<void> _saveEvent(AppLocalizations loc) async {
    final routeScope = WidgetsRouteScope.maybeOf(context);
    final route = ModalRoute.of(context);
    final calendarCurrent = widget.controllerCalendar
        ?.captureCalendarMemoryScope();
    bool isCurrent() =>
        mounted &&
        routeScope?.isCurrent() != false &&
        calendarCurrent?.call() != false;
    if (_isSaving || !isCurrent()) return;
    if (controllerAdd.hasInvalidDates) {
      final sub = controllerAdd.hasInvalidDateRange()
          ? null
          : controllerAdd.firstInvalidDateSubEvent;
      if (sub != null) setState(() => _expandedSubEventId = sub.id);
      revealEventSchedule(
        context: context,
        anchor: sub == null ? _mainSchedule : GlobalObjectKey(sub),
        scrollController: _scrollController,
        atStart: sub == null,
      );
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (controllerAdd.name.trim().isEmpty) {
      setState(() => _saveFailure = loc.eventSaveError);
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
      return;
    }

    setState(() {
      _isSaving = true;
      _saveFailure = null;
    });
    try {
      FocusScope.of(context).unfocus();

      EventItem event = controllerAdd.toEventItem();
      final original = widget.existingEvent;
      final sharedOwner = original?.sharedCalendarEditable == true
          ? original?.account
          : null;
      final readDay =
          widget.loadOfflineEventsOfDay ??
          widget.controllerCalendar!.readEventsForConflict;
      final report = await controllerAdd.checkDraftConflicts(
        event,
        sharedOwner == null
            ? readDay
            : (day) async => (await readDay(day))
                  .where((other) => other.account == sharedOwner)
                  .toList(growable: false),
        isCurrent: () => isCurrent() && route?.isCurrent != false,
      );
      if (report == null || !isCurrent() || route?.isCurrent == false) return;
      bool maySave() =>
          isCurrent() &&
          widget.controllerCalendar?.canSaveCalendarDraft(original) != false;
      if (report.conflicts.isNotEmpty) {
        final shouldContinue = await confirmCalendarConflict(
          context,
          report: report,
          scope: (
            changes: Listenable.merge([
              routeScope?.changes,
              widget.controllerCalendar,
              widget.controllerCalendar?.auth,
            ]),
            isCurrent: isCurrent,
          ),
          maySave: maySave,
        );
        if (!shouldContinue || !maySave() || route?.isCurrent == false) return;
      }
      final saveOffline = widget.saveOffline;
      final EditorSaveResult feedback;
      if (saveOffline != null) {
        feedback = await saveOffline(
          event,
          isNew: widget.existingEvent == null,
        );
      } else {
        event = await controllerAdd.prepareForSave(event);
        if (!isCurrent()) return;
        feedback = await widget.controllerCalendar!.saveEventWithFeedback(
          oldEvent: widget.existingEvent ?? event,
          newEvent: event,
          isNew: widget.existingEvent == null,
        );
      }
      final hasReminderChange =
          event.reminderOptions.isNotEmpty ||
          widget.existingEvent?.reminderOptions.isNotEmpty == true;
      if (!isCurrent()) return;
      unawaited(
        showEditorSaveFeedback(
          context,
          hasReminderChange
              ? feedback
              : EditorSaveResult(
                  isCurrent: feedback.isCurrent,
                  issues: feedback.issues?.then(
                    (issues) => issues
                        .where(
                          (issue) => issue.kind != EditorSaveIssueKind.reminder,
                        )
                        .toList(),
                  ),
                ),
          isCurrent: calendarCurrent ?? () => true,
        ),
      );
      if (context.mounted) {
        setState(() {
          _hasUnsavedChanges = false;
          _allowPop = true;
        });
        await Future<void>.delayed(Duration.zero);
        if (isCurrent() && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context, event);
        }
      }
    } on EventSaveException catch (error) {
      if (!isCurrent()) return;
      final message = switch (error.error) {
        EventSaveError.missingName => loc.eventSaveError,
        EventSaveError.duplicate => loc.eventAlreadyExists,
        EventSaveError.permissionDenied ||
        EventSaveError.standardReviewRequiresCleanDraft ||
        EventSaveError.postingSuspended => loc.eventSaveFailed,
      };
      setState(() => _saveFailure = message);
    } catch (error) {
      if (!isCurrent()) return;
      final message = subscriptionErrorMessage(loc, error);
      if (await showCloudQuotaGuidance(
        context,
        message: message,
        resource: cloudQuotaResource(error),
      )) {
        return;
      }
      if (!isCurrent()) return;
      setState(
        () => _saveFailure = message.isNotEmpty ? message : loc.eventSaveFailed,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _retryConflictCheck(Future<void> Function() retry) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await retry();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  RouteViewScope _captureEditorScope() {
    final parent = WidgetsRouteScope.maybeOf(context);
    final calendar = widget.controllerCalendar;
    final calendarCurrent = calendar?.captureCalendarMemoryScope();
    return (
      changes: Listenable.merge([parent?.changes, calendar, calendar?.auth]),
      isCurrent: () =>
          mounted &&
          parent?.isCurrent() != false &&
          calendarCurrent?.call() != false,
    );
  }

  Future<void> _editRepeat() async {
    if (_isSaving || !controllerAdd.canEditRepeat) return;
    final route = ModalRoute.of(context);
    final scope = _captureEditorScope();
    final rule = await showCalendarRepeatDialog(
      context: context,
      start: controllerAdd.startDate,
      rule: controllerAdd.repeatOptions,
      scope: scope,
    );
    if (rule != null &&
        scope.isCurrent() &&
        route?.isCurrent != false &&
        !_isSaving) {
      controllerAdd.setDraftRepeatRule(rule);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final fields = {
      EventFields.name: loc.activityName,
      EventFields.type: loc.keywords,
      EventFields.description: loc.description,
    };
    Map<String, String> selectFields(List<String> keys) => {
      for (final key in keys) key: fields[key]!,
    };
    final ink = DashboardNotebookTone.sage.accent(context);
    return ChangeNotifierProvider.value(
      value: controllerAdd,
      child: WidgetsEditorPopGuard(
        hasChanges: _hasUnsavedChanges,
        notebook: true,
        captureScope: _captureEditorScope,
        allowExit: _allowPop,
        saving: _isSaving,
        child: Scaffold(
          appBar: AppBar(title: Text(loc.eventAddEdit)),
          bottomNavigationBar: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: _saveBar(loc, ink),
          ),
          body: SafeArea(
            bottom: false,
            child: IgnorePointer(
              ignoring: _isSaving,
              child: Form(
                key: _formKey,
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                  children: [
                    _notebookCard(
                      ink,
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ..._buildTextFields(
                              loc: loc,
                              ctl: controllerAdd,
                              fields: selectFields([EventFields.name]),
                            ),
                            Gaps.h8,
                            _buildScheduleCards(),
                          ],
                        ),
                      ),
                    ),
                    Gaps.h8,
                    EventPlaceLinkEditor(draft: controllerAdd.placeLinkDraft()),
                    Gaps.h8,
                    _notebookCard(
                      ink,
                      ListenableBuilder(
                        listenable: controllerAdd,
                        builder: (_, _) => CalendarRepeatSettingTile(
                          rule: controllerAdd.repeatOptions,
                          start: controllerAdd.startDate,
                          onTap: controllerAdd.canEditRepeat
                              ? _editRepeat
                              : null,
                        ),
                      ),
                    ),
                    Gaps.h8,
                    _notebookCard(
                      DashboardNotebookTone.lilac.accent(context),
                      ExpansionTile(
                        controller: _advanced,
                        shape: const Border(),
                        collapsedShape: const Border(),
                        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          12,
                          0,
                          12,
                          12,
                        ),
                        title: Text(loc.calendarEditorAdvanced),
                        subtitle: _advancedSummary(loc),
                        children: [
                          ..._buildTextFields(
                            loc: loc,
                            ctl: controllerAdd,
                            fields: selectFields([
                              EventFields.description,
                              EventFields.type,
                            ]),
                          ),
                        ],
                      ),
                    ),
                    Gaps.h8,
                    _notebookCard(
                      DashboardNotebookTone.lilac.accent(context),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: ListenableBuilder(
                          listenable: controllerAdd,
                          builder: (_, _) => CalendarSubEventTimeline(
                            rows: controllerAdd.subEvents,
                            expandedId: _expandedSubEventId,
                            expandedHeaderKey: _expandedSubHeader,
                            onToggle: _toggleSubEvent,
                            onAdd: _addSubEvent,
                            buildEditor: (id) => _buildSubEventFields(
                              loc: loc,
                              id: id,
                              fields: fields,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _notebookCard(Color accent, Widget child) => Card(
    margin: EdgeInsets.zero,
    elevation: 0,
    color: notebookPaper(context),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: accent.withValues(alpha: .25)),
    ),
    child: child,
  );

  Widget _advancedSummary(AppLocalizations loc) {
    final controls =
        {
          EventFields.description: loc.description,
          EventFields.type: loc.keywords,
        }.map(
          (key, label) =>
              MapEntry(controllerAdd.getController(key: key), label),
        );
    return ListenableBuilder(
      listenable: Listenable.merge([controllerAdd, ...controls.keys]),
      builder: (context, _) {
        final reminders = controllerAdd.reminderOptions;
        final summary = [
          if (reminders.isNotEmpty)
            reminders.map((option) => option.label(loc)).join(', '),
          for (final entry in controls.entries)
            if (entry.key.text.trim().isNotEmpty) entry.value,
        ];
        return Text(
          summary.join(' · '),
          style: Theme.of(context).textTheme.bodySmall,
        );
      },
    );
  }

  Widget _saveBar(AppLocalizations loc, Color ink) => NotebookActionBar(
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_saveFailure case final message?) WidgetsEditorSaveError(message),
          ListenableBuilder(
            listenable: controllerAdd,
            builder: (_, _) {
              final retry = controllerAdd.conflictRetry;
              if (retry == null) return const SizedBox.shrink();
              return Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(loc.calendarConflictReadFailed),
                  TextButton(
                    onPressed: _isSaving
                        ? null
                        : () => _retryConflictCheck(retry),
                    child: Text(loc.retry),
                  ),
                ],
              );
            },
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              onPressed: _isSaving || _allowPop ? null : () => _saveEvent(loc),
              style: FilledButton.styleFrom(
                backgroundColor: ink,
                foregroundColor: notebookPaper(context),
              ),
              child: _isSaving
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            semanticsLabel: loc.loading,
                          ),
                        ),
                        Gaps.w8,
                        Flexible(child: Text(loc.save)),
                      ],
                    )
                  : Text(loc.save),
            ),
          ),
        ],
      ),
    ),
  );

  void _addSubEvent() {
    final id = controllerAdd.addSubEvent();
    setState(() => _expandedSubEventId = id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _expandedSubEventId != id) return;
      final header = _expandedSubHeader.currentContext;
      if (header == null) return;
      unawaited(
        Scrollable.ensureVisible(
          header,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          alignment: .15,
        ),
      );
    });
  }

  void _toggleSubEvent(String id) {
    FocusScope.of(context).unfocus();
    setState(() {
      _expandedSubEventId = _expandedSubEventId == id ? null : id;
    });
  }

  // =====================================================
  // 🧱 組件建構部分
  // =====================================================
  List<Widget> _buildTextFields({
    required AppLocalizations loc,
    required ControllerPageCalendarAdd ctl,
    required Map<String, String> fields,
    String? index,
  }) {
    final Map<String, String> currentFields = Map.from(fields);
    return currentFields.entries.map((e) {
      final keyField = index == null ? e.key : '${e.key}_sub_$index';
      return WidgetsSpeechInputField(
        field: keyField,
        label: e.value,
        textController: ctl.getController(key: keyField),
        speechController: ctl,
        onChanged: (v) => ctl.updateField(keyField, v, false),
      );
    }).toList();
  }

  Widget _buildScheduleCards({String? subEventId}) {
    return Consumer<ControllerPageCalendarAdd>(
      builder: (_, ctl, _) {
        int? subIndex() => subEventId == null
            ? null
            : ctl.subEvents.indexWhere((event) => event.id == subEventId);
        final index = subIndex();
        if (index == -1) return const SizedBox.shrink();
        final sub = index == null ? null : ctl.subEvents[index];
        return EventScheduleCards(
          key: sub == null ? _mainSchedule : GlobalObjectKey(sub),
          startDate: sub == null ? ctl.startDate : sub.startDate,
          endDate: sub == null ? ctl.endDate : sub.endDate,
          startTime: sub == null ? ctl.startTime : sub.startTime,
          endTime: sub == null ? ctl.endTime : sub.endTime,
          invalidDateRange: ctl.hasInvalidDateRange(index: index),
          captureScope: _captureEditorScope,
          onDateChanged: (date, {required isStart}) {
            final current = subIndex();
            if (current != -1) {
              ctl.setDate(date, isStart: isStart, index: current);
            }
          },
          onTimeChanged: (time, {required isStart}) {
            final current = subIndex();
            return current == -1
                ? null
                : ctl.setTime(time, isStart: isStart, index: current);
          },
        );
      },
    );
  }

  Widget _buildSubEventFields({
    required AppLocalizations loc,
    required Map<String, String> fields,
    required String id,
  }) => Column(
    children: [
      _buildScheduleCards(subEventId: id),
      ..._buildTextFields(
        loc: loc,
        ctl: controllerAdd,
        index: id,
        fields: fields,
      ),
      Gaps.h8,
      EventPlaceLinkEditor(draft: controllerAdd.placeLinkDraft(subEventId: id)),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton.icon(
          icon: const Icon(Icons.delete_outline),
          label: Text(loc.calendarRemoveSubEvent),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => _removeSubEvent(id, loc),
        ),
      ),
    ],
  );

  Future<void> _removeSubEvent(String id, AppLocalizations loc) async {
    final index = controllerAdd.indexOfSubEvent(id);
    if (index < 0) return;
    FocusScope.of(context).unfocus();
    final scope = _captureEditorScope();
    final route = ModalRoute.of(context);
    final name = controllerAdd.subEvents[index].name.trim();
    final confirmed = await showConfirmationDialog(
      context: context,
      scope: scope,
      content: loc.deleteNumberedItem(
        index + 1,
        name.isEmpty ? loc.calendarUntitledSubEvent : name,
      ),
      confirmText: loc.calendarRemoveSubEvent,
      cancelText: loc.cancel,
    );
    if (!confirmed ||
        !mounted ||
        route?.isCurrent == false ||
        !scope.isCurrent() ||
        _isSaving) {
      return;
    }
    if (_expandedSubEventId == id) {
      setState(() => _expandedSubEventId = null);
    }
    controllerAdd.removeSubEvent(id);
  }
}
