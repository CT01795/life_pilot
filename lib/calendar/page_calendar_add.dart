import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_event_editor_pop_guard.dart';
import 'package:life_pilot/event/widgets_event_date_alert.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_page_calendar_add.dart';
import 'package:life_pilot/event/event_save_exception.dart';
import 'package:life_pilot/event/widgets_event_country_dropdown.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_speech_input_field.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/event_latln.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/subscription/widgets_quota_guidance.dart';

class PageCalendarAdd extends StatefulWidget {
  final ControllerCalendar? controllerCalendar;
  final String? offlineAccount;
  final Future<List<EventItem>> Function(DateTime)? loadOfflineEventsOfDay;
  final Future<bool> Function(EventItem, {required bool isNew})? saveOffline;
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
    required Future<bool> Function(EventItem, {required bool isNew})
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
  bool _isSaving = false;
  bool _hasUnsavedChanges = false;
  bool _allowPop = false;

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
    controllerAdd.dispose();
    super.dispose();
  }

  void _markUnsavedChanges() {
    controllerAdd.invalidateDraftConflictCheck();
    if (!mounted || _hasUnsavedChanges) return;
    setState(() => _hasUnsavedChanges = true);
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
      await showEventDateAlert(context);
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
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
      final conflicts = await controllerAdd.checkDraftConflicts(
        event,
        sharedOwner == null
            ? readDay
            : (day) async => (await readDay(day))
                  .where((other) => other.account == sharedOwner)
                  .toList(growable: false),
        isCurrent: () => isCurrent() && route?.isCurrent != false,
      );
      if (conflicts == null || !isCurrent()) return;
      if (conflicts.isNotEmpty) {
        final details = conflicts
            .take(3)
            .map((conflict) => _conflictLabel(conflict))
            .join('\n');
        final shouldContinue = await showConfirmationDialog(
          context: context,
          content: loc.scheduleConflictBeforeSave(conflicts.length, details),
          confirmText: loc.continueLabel,
          cancelText: loc.cancel,
        );
        if (!shouldContinue || !isCurrent()) return;
      }
      final saveOffline = widget.saveOffline;
      final bool deviceUpdated;
      if (saveOffline != null) {
        deviceUpdated = await saveOffline(
          event,
          isNew: widget.existingEvent == null,
        );
      } else {
        event = await ClusterItem.getLatLngFromAddressItem(event);
        if (!isCurrent()) return;
        deviceUpdated = await widget.controllerCalendar!
            .saveEventWithNotification(
              oldEvent: widget.existingEvent ?? event,
              newEvent: event,
              isNew: widget.existingEvent == null,
            );
      }
      final hasReminderChange =
          event.reminderOptions.isNotEmpty ||
          widget.existingEvent?.reminderOptions.isNotEmpty == true;
      if (!isCurrent()) return;
      AppNavigator.showSnackBar(
        hasReminderChange && !deviceUpdated
            ? '${loc.eventSaved}\n${loc.alarmSettingsSavedDeviceNotUpdated}'
            : loc.eventSaved,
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
        EventSaveError.permissionDenied => loc.eventSaveFailed,
      };
      AppNavigator.showErrorBar(message);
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
      AppNavigator.showErrorBar(
        message.isNotEmpty ? message : loc.eventSaveFailed,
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

  String _conflictLabel(EventItem event) {
    final startTime = event.startTime;
    final time = startTime == null
        ? ''
        : MaterialLocalizations.of(context).formatTimeOfDay(startTime);
    return time.isEmpty ? '• ${event.name}' : '• $time  ${event.name}';
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    Map<String, String> fields = {
      EventFields.name: loc.activityName,
      EventFields.country: _countryLabel(),
      EventFields.city: loc.city,
      EventFields.location: loc.location,
      EventFields.type: loc.keywords,
      EventFields.masterUrl: loc.masterUrl,
      EventFields.description: loc.description,
      //EventFields.fee: loc.fee,
      //EventFields.unit: loc.sponsor,
      //EventFields.ageMin: loc.ageMin,
      //EventFields.ageMax: loc.ageMax,
      //EventFields.isFree: loc.isFree,
      //EventFields.priceMin: loc.priceMin,
      //EventFields.priceMax: loc.priceMax,
      //EventFields.isOutdoor: loc.isOutdoor,
    };
    return ChangeNotifierProvider.value(
      value: controllerAdd,
      child: Scaffold(
        appBar: AppBar(
          title: Text(loc.eventAddEdit),
          actions: [
            EventEditorPopGuard(
              hasChanges: _hasUnsavedChanges,
              allowExit: _allowPop,
              saving: _isSaving,
              child: TextButton(
                onPressed: _isSaving ? null : () => _saveEvent(loc),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  disabledForegroundColor: Colors.white70,
                ),
                child: _isSaving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(loc.save),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              controller: _scrollController,
              padding: Insets.directionalL4R4T4B8,
              children: [
                _buildDateTimeRow(loc: loc, ctl: controllerAdd),
                ListenableBuilder(
                  listenable: controllerAdd,
                  builder: (_, _) {
                    final retry = controllerAdd.conflictRetry;
                    if (retry == null) return const SizedBox.shrink();
                    return ListTile(
                      title: Text(loc.dashboardLoadFailed),
                      trailing: TextButton(
                        onPressed: _isSaving
                            ? null
                            : () => _retryConflictCheck(retry),
                        child: Text(loc.retry),
                      ),
                    );
                  },
                ),
                ..._buildTextFields(
                  loc: loc,
                  ctl: controllerAdd,
                  fields: fields,
                ),
                Gaps.h16,
                Text(loc.eventSub),
                Selector<ControllerPageCalendarAdd, int>(
                  selector: (_, ctl) => ctl.subEvents.length,
                  builder: (_, length, _) {
                    return Column(
                      children: List.generate(
                        length,
                        (index) => _buildSubEventCard(
                          loc: loc,
                          ctl: controllerAdd,
                          index: index,
                          fields: fields,
                        ),
                      ),
                    );
                  },
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    controllerAdd.addSubEvent();
                    // 自動滑到最下
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      if (_scrollController.hasClients) {
                        _scrollController.animateTo(
                          _scrollController.position.maxScrollExtent,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                      }
                    });
                  },
                  icon: const Icon(Icons.add),
                  label: Text(loc.eventAddSub),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _countryLabel() => AppLocalizations.of(context)!.country;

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
      if (e.key == EventFields.country) {
        return WidgetsEventCountryDropdown(
          label: e.value,
          value: ctl.getController(key: keyField).text,
          onChanged: (value) => ctl.updateField(keyField, value, false),
        );
      }
      return WidgetsSpeechInputField(
        field: keyField,
        label: e.value,
        textController: ctl.getController(key: keyField),
        speechController: ctl,
        onChanged: (v) => ctl.updateField(keyField, v, false),
      );
    }).toList();
  }

  Widget _buildDateTimeRow({
    required AppLocalizations loc,
    required ControllerPageCalendarAdd ctl,
    int? index,
  }) {
    return Consumer<ControllerPageCalendarAdd>(
      builder: (_, ctl, _) {
        final dStart = index == null
            ? ctl.startDate
            : ctl.subEvents[index].startDate;
        final dEnd = index == null ? ctl.endDate : ctl.subEvents[index].endDate;
        final tStart = index == null
            ? ctl.startTime
            : ctl.subEvents[index].startTime;
        final tEnd = index == null ? ctl.endTime : ctl.subEvents[index].endTime;

        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildDateTile(
                    loc: loc,
                    date: dStart,
                    onTap: () async {
                      final picked = await showScopedDatePicker(
                        context: context,
                        initialDate: dStart ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );

                      if (picked != null) {
                        ctl.setDate(picked, isStart: true, index: index);
                        if (ctl.hasInvalidDateRange(index: index)) {
                          await showEventDateAlert(context);
                        }
                      }
                    },
                    type: CalendarMisc.startToS,
                  ),
                ),
                const Text(' ~ '),
                Expanded(
                  child: _buildDateTile(
                    loc: loc,
                    date: dEnd,
                    onTap: () async {
                      final picked = await showScopedDatePicker(
                        context: context,
                        initialDate: dEnd ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );

                      if (picked != null) {
                        ctl.setDate(picked, isStart: false, index: index);
                        if (ctl.hasInvalidDateRange(index: index)) {
                          await showEventDateAlert(context);
                        }
                      }
                    },
                    type: CalendarMisc.endToE,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: _buildTimeTile(
                    loc: loc,
                    time: tStart,
                    onTap: () async {
                      final picked = await showScopedTimePicker(
                        context: context,
                        initialTime: tStart ?? TimeOfDay.now(),
                      );

                      if (picked != null) {
                        ctl.setTime(picked, isStart: true, index: index);
                      }
                    },
                    type: CalendarMisc.startToS,
                  ),
                ),
                const Text(' ~ '),
                Expanded(
                  child: _buildTimeTile(
                    loc: loc,
                    time: tEnd,
                    onTap: () async {
                      final picked = await showScopedTimePicker(
                        context: context,
                        initialTime: tEnd ?? TimeOfDay.now(),
                      );

                      if (picked != null) {
                        ctl.setTime(picked, isStart: false, index: index);
                      }
                    },
                    type: CalendarMisc.endToE,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  // =====================================================
  // 📅 時間與日期選擇
  // =====================================================
  Widget _buildDateTile({
    required AppLocalizations loc,
    DateTime? date,
    required VoidCallback onTap,
    required String type,
  }) {
    final text = date != null
        ? date.formatDateString(passYear: false, formatShow: true)
        : (type == CalendarMisc.startToS ? loc.startDate : loc.endDate);
    return ListTile(
      contentPadding: Insets.e0,
      visualDensity: VisualDensity(horizontal: -4, vertical: -2),
      subtitle: Text(text, textAlign: TextAlign.center),
      trailing: const Icon(Icons.calendar_today),
      onTap: onTap,
    );
  }

  Widget _buildTimeTile({
    required AppLocalizations loc,
    TimeOfDay? time,
    required VoidCallback onTap,
    required String type,
  }) {
    final text =
        time?.format(context) ??
        (type == CalendarMisc.startToS ? loc.startTime : loc.endTime);
    return ListTile(
      contentPadding: Insets.e0,
      visualDensity: VisualDensity(horizontal: -4, vertical: -2),
      subtitle: Text(text, textAlign: TextAlign.center),
      trailing: const Icon(Icons.access_time),
      onTap: onTap,
    );
  }

  Widget _buildSubEventCard({
    required AppLocalizations loc,
    required ControllerPageCalendarAdd ctl,
    required Map<String, String> fields,
    required int index,
  }) {
    final d = ctl.subEvents[index];

    return Card(
      key: ValueKey(d.id),
      color: index % 2 == 0 ? Colors.blueGrey[50] : Colors.grey[300],
      child: Padding(
        padding: Insets.all4,
        child: Column(
          children: [
            _buildDateTimeRow(loc: loc, ctl: ctl, index: index),
            ..._buildTextFields(
              loc: loc,
              ctl: ctl,
              index: d.id,
              fields: fields,
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '#${index + 1} ${DateFormat('MM/dd').format(d.startDate!)} ${d.startTime!.format(context)} ${d.name.substring(0, d.name.length > 5 ? 5 : d.name.length)}${d.name.length > 5 ? '...' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.pinkAccent),
                  tooltip: loc.delete,
                  onPressed: () async {
                    final event = ctl
                        .subEvents[index]; // 假設你有 subEvents list 裡的 item 為 event
                    final shouldDelete = await showConfirmationDialog(
                      context: context,
                      content: loc.deleteNumberedItem(index + 1, event.name),
                      confirmText: loc.delete,
                      cancelText: loc.cancel,
                    );

                    if (shouldDelete == true) {
                      controllerAdd.removeSubEvent(index);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
