import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/model_calendar_sharing.dart';
import 'package:life_pilot/calendar/model_calendar_sharing_failure.dart';
import 'package:life_pilot/calendar/service_calendar_sharing.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/text_normalization.dart';
import 'package:life_pilot/utils/model_keyword_projection.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/utils/widgets/widgets_adaptive_button.dart';
import 'package:provider/provider.dart';

class CalendarSharingDialog extends StatefulWidget {
  const CalendarSharingDialog({
    required this.service,
    required this.visibleEvents,
    required this.onSharingChanged,
    super.key,
  });

  final ServiceCalendarSharing service;
  final List<EventItem> visibleEvents;
  final Future<void> Function() onSharingChanged;

  @override
  State<CalendarSharingDialog> createState() => _CalendarSharingDialogState();
}

class _SentEventPageState {
  _SentEventPageState(this.initial);
  final Future<SharedCalendarEventPage> initial;
  SharedCalendarEventPage? appended;
  bool loading = false;
  bool failed = false;
}

class _CalendarSharingDialogState extends State<CalendarSharingDialog> {
  final _emailsController = TextEditingController();
  final _sentSearchController = TextEditingController();
  final _receivedSearchController = TextEditingController();
  final _eventSearchController = TextEditingController();
  final _dialogScrollController = ScrollController();
  final _sentSearch = ModelKeywordProjection<CalendarShareInvitation>();
  final _receivedSearch = ModelKeywordProjection<CalendarShareInvitation>();
  final _eventSearch = ModelKeywordProjection<CalendarShareableEvent>();
  late Future<CalendarSharingState> _state;
  bool _submitting = false;
  bool _silentlyRefreshing = false;
  String? _emailError;
  bool _eventSelectionError = false;
  bool _wholeCalendar = false;
  bool _confirmingWholeShare = false;
  final Set<String> _selectedEventIds = {};
  final Set<String> _expandedSentInvitationIds = {};
  final _sentEventReads = <String, _SentEventPageState>{};

  @override
  void initState() {
    super.initState();
    _state = _loadState();
  }

  @override
  void dispose() {
    _emailsController.dispose();
    _sentSearchController.dispose();
    _receivedSearchController.dispose();
    _eventSearchController.dispose();
    _dialogScrollController.dispose();
    super.dispose();
  }

  Future<CalendarSharingState> _loadState() async {
    final auth = context.read<ControllerAuth>();
    final account = auth.currentAccount;
    final revision = auth.personalDataRevision;
    final state = await widget.service.load(
      visibleEvents: widget.visibleEvents,
    );
    if (auth.currentAccount != account ||
        auth.personalDataRevision != revision) {
      throw StateError('Calendar sharing account changed.');
    }
    if (mounted &&
        _emailsController.text.trim().isEmpty &&
        state.sent.isNotEmpty) {
      _emailsController.text = state.sent.first.invitedEmail;
    }
    return state;
  }

  void _reload() {
    final nextState = _loadState();
    setState(() {
      _sentEventReads.clear();
      _state = nextState;
    });
  }

  Future<void> _refreshSilently() async {
    if (!mounted || _submitting || _silentlyRefreshing) return;
    setState(() => _silentlyRefreshing = true);
    try {
      final nextState = await _loadState();
      if (!mounted) return;
      setState(() {
        _sentEventReads.clear();
        _state = Future.value(nextState);
      });
    } catch (_) {
      // Keep the last usable state when an explicit refresh fails.
    } finally {
      if (mounted) setState(() => _silentlyRefreshing = false);
    }
  }

  Future<void> _run(
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    if (_submitting || _silentlyRefreshing || _confirmingWholeShare) return;
    setState(() => _submitting = true);
    try {
      await action();
      if (mounted) {
        _reload();
        if (successMessage != null) {
          final messenger = ScaffoldMessenger.of(context);
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(successMessage)));
        }
      }
    } catch (error) {
      if (mounted) {
        final loc = AppLocalizations.of(context)!;
        final message = error is CalendarSharingFailure
            ? switch (error.code) {
                'quota' => loc.calendarInvitationQuotaExceeded,
                'duplicate' => loc.calendarInvitationDuplicate,
                'account_not_found' => loc.calendarInvitationAccountNotFound,
                'invalid_email' => loc.invalidEmail,
                'self_invite' => loc.calendarInvitationSelfInvite,
                'event_unavailable' => loc.calendarInvitationEventUnavailable,
                'stale_invitation' => loc.calendarInvitationStateChanged,
                _ => loc.calendarInvitationFailedWithReason(
                  error.details ?? error.code,
                ),
              }
            : loc.calendarInvitationFailed;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
        // Re-read the actual server state even when an older backend reports
        // a failure after it has already changed the invitation.
        _reload();
      }
      return;
    } finally {
      if (mounted) setState(() => _submitting = false);
    }

    if (!mounted) return;
    try {
      await widget.onSharingChanged();
    } catch (_) {
      // The dialog reload above remains available if the parent refresh fails.
    }
  }

  Future<void> _invite() async {
    if (_submitting || _silentlyRefreshing || _confirmingWholeShare) return;
    final loc = AppLocalizations.of(context)!;
    final emails = _splitEmails(_emailsController.text);
    final invalidEmail = emails.any(
      (email) => !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email),
    );
    if (emails.isEmpty ||
        invalidEmail ||
        (!_wholeCalendar && _selectedEventIds.isEmpty)) {
      setState(() {
        _emailError = emails.isEmpty
            ? loc.noEmailError
            : invalidEmail
            ? loc.invalidEmail
            : null;
        _eventSelectionError = !_wholeCalendar && _selectedEventIds.isEmpty;
      });
      // The fixed footer can be used while the recipient field is offscreen.
      if ((emails.isEmpty || invalidEmail) &&
          _dialogScrollController.hasClients) {
        await _dialogScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
      return;
    }
    setState(() {
      _emailError = null;
      _eventSelectionError = false;
    });
    final eventIds = Set<String>.unmodifiable(_selectedEventIds);
    final whole = _wholeCalendar;
    if (whole) {
      final scope = capturePersonalDataRouteScope(
        context.read<ControllerAuth>(),
      );
      _confirmingWholeShare = true;
      final bool confirmed;
      try {
        confirmed = await showConfirmationDialog(
          context: context,
          scope: scope,
          content: loc.calendarWholeShareDescription,
          confirmText: loc.calendarSendShare,
          cancelText: loc.cancel,
        );
      } finally {
        _confirmingWholeShare = false;
      }
      if (!confirmed || !mounted || !scope.isCurrent()) return;
    }
    await _run(
      () => whole
          ? widget.service.inviteEditors(emails)
          : widget.service.inviteAll(emails, eventIds),
      successMessage: loc.calendarInvitationSent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text(loc.calendarSharing)),
          IconButton(
            tooltip: loc.retry,
            onPressed: _submitting || _silentlyRefreshing
                ? null
                : _refreshSilently,
            icon: _silentlyRefreshing
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      content: SizedBox(
        width: MediaQuery.sizeOf(context).width.clamp(0, 560).toDouble(),
        child: FutureBuilder<CalendarSharingState>(
          future: _state,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 160,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return SizedBox(
                height: 180,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_outlined, size: 40),
                      Gaps.h8,
                      Text(loc.calendarInvitationFailed),
                      Gaps.h8,
                      OutlinedButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh),
                        label: AdaptiveButtonLabel(loc.retry),
                      ),
                    ],
                  ),
                ),
              );
            }
            final state = snapshot.data!;
            final auth = context.watch<ControllerAuth>();
            final sent = _sentSearch.select(
              source: state.sent,
              keyword: _sentSearchController.text,
              valuesOf: (item) => [item.invitedEmail],
            );
            final received = _receivedSearch.select(
              source: state.received,
              keyword: _receivedSearchController.text,
              valuesOf: (item) => [item.sharedBy],
            );
            final material = MaterialLocalizations.of(context);
            final shareableEvents = _eventSearch.select(
              source: state.shareableEvents,
              keyword: _eventSearchController.text,
              presentationKey: material,
              valuesOf: (event) => _eventSearchValues(event, material),
            );
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.7,
              ),
              child: Scrollbar(
                controller: _dialogScrollController,
                thumbVisibility: true,
                thickness: 4,
                radius: const Radius.circular(8),
                child: ListView(
                  controller: _dialogScrollController,
                  shrinkWrap: true,
                  padding: const EdgeInsetsDirectional.only(end: 10),
                  children: [
                    if (auth.preferredStorage == DataStorageLocation.cloud)
                      SubscriptionUsageBanner.fromUsage(state.shareUsage),
                    if (_submitting) ...[
                      const LinearProgressIndicator(),
                      Gaps.h16,
                    ],
                    _sectionTitle(context, loc.calendarInvite),
                    Gaps.h8,
                    TextField(
                      controller: _emailsController,
                      enabled: !_submitting,
                      minLines: 1,
                      maxLines: 3,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        hintText: loc.calendarInviteHint,
                        errorText: _emailError,
                        suffixIcon: _wholeCalendar
                            ? null
                            : IconButton(
                                tooltip: loc.calendarInvite,
                                onPressed: _submitting ? null : _invite,
                                icon: const Icon(Icons.send),
                              ),
                      ),
                      onChanged: (_) {
                        if (_emailError != null) {
                          setState(() => _emailError = null);
                        }
                      },
                      onSubmitted: _wholeCalendar ? null : (_) => _invite(),
                    ),
                    _emailChips(context),
                    if (state.wholeCalendarAvailable)
                      SwitchListTile(
                        value: _wholeCalendar,
                        title: Text(loc.calendarWholeShare),
                        subtitle: Text(
                          _wholeCalendar
                              ? loc.calendarWholeShareDescription
                              : loc.calendarSelectedReadOnly,
                        ),
                        onChanged: _submitting
                            ? null
                            : (whole) => setState(() {
                                _wholeCalendar = whole;
                                _eventSelectionError = false;
                              }),
                      ),
                    Gaps.h16,
                    _expandableSection(
                      context: context,
                      title: loc.calendarSentInvitations,
                      count: sent.length,
                      children: [
                        _keywordField(
                          context: context,
                          controller: _sentSearchController,
                          label: loc.calendarSearchEmail,
                        ),
                        if (sent.isEmpty)
                          _emptySection(context, loc.noData)
                        else
                          for (final invitation in sent)
                            _sentInvitationTile(context, loc, invitation),
                      ],
                    ),
                    Gaps.h16,
                    _expandableSection(
                      context: context,
                      title: loc.calendarReceivedInvitations,
                      count: received.length,
                      children: [
                        _keywordField(
                          context: context,
                          controller: _receivedSearchController,
                          label: loc.calendarSearchEmail,
                        ),
                        if (received.isEmpty)
                          _emptySection(context, loc.noData)
                        else
                          for (final invitation in received)
                            _receivedInvitationTile(context, loc, invitation),
                      ],
                    ),
                    Gaps.h16,
                    if (!_wholeCalendar)
                      _expandableSection(
                        context: context,
                        title: loc.calendarShareEvents,
                        count: shareableEvents.length,
                        children: [
                          _keywordField(
                            context: context,
                            controller: _eventSearchController,
                            label: loc.calendarSearchEvent,
                          ),
                          if (shareableEvents.isEmpty)
                            _emptySection(
                              context,
                              loc.calendarNoShareableEvents,
                            )
                          else ...[
                            CheckboxListTile(
                              contentPadding: const EdgeInsetsDirectional.only(
                                start: 4,
                                end: 12,
                              ),
                              value: shareableEvents.every(
                                (event) => _selectedEventIds.contains(event.id),
                              ),
                              title: Text(loc.calendarShareAllEvents),
                              onChanged: _submitting
                                  ? null
                                  : (selected) => setState(() {
                                      if (selected == true) {
                                        _selectedEventIds.addAll(
                                          shareableEvents.map(
                                            (event) => event.id,
                                          ),
                                        );
                                      } else {
                                        _selectedEventIds.removeAll(
                                          shareableEvents.map(
                                            (event) => event.id,
                                          ),
                                        );
                                      }
                                      _eventSelectionError = false;
                                    }),
                            ),
                            for (final event in shareableEvents)
                              _shareableEventTile(context, event),
                          ],
                        ],
                      ),
                    if (_eventSelectionError)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: 12,
                          top: 6,
                        ),
                        child: Text(
                          loc.calendarSelectEventRequired,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.error,
                              ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: Text(loc.close),
        ),
        // Dialog actions stay outside the scrollable event list, reserving
        // their own space rather than covering the selected events.
        Tooltip(
          message: !_wholeCalendar && _selectedEventIds.isEmpty
              ? loc.calendarSelectEventRequired
              : loc.calendarSendShare,
          child: FilledButton.icon(
            key: const ValueKey('calendar-share-send'),
            onPressed:
                _submitting ||
                    _silentlyRefreshing ||
                    (!_wholeCalendar && _selectedEventIds.isEmpty)
                ? null
                : _invite,
            icon: Badge.count(
              count: _selectedEventIds.length,
              isLabelVisible: !_wholeCalendar && _selectedEventIds.isNotEmpty,
              child: const Icon(Icons.send),
            ),
            label: AdaptiveButtonLabel(loc.calendarSendShare),
          ),
        ),
      ],
    );
  }

  Iterable<String> _eventSearchValues(
    CalendarShareableEvent event,
    MaterialLocalizations material,
  ) {
    final date = event.startDate?.toLocal();
    return <String>[
      event.name,
      if (date != null) ...[
        material.formatShortDate(date),
        '${date.year}-${padIntValue(date.month)}-${padIntValue(date.day)}',
        '${date.year}/${date.month}/${date.day}',
      ],
    ];
  }

  Widget _keywordField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
  }) {
    final loc = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          isDense: true,
          labelText: label,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: loc.clear,
                  onPressed: () {
                    controller.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close),
                ),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _shareableEventTile(
    BuildContext context,
    CalendarShareableEvent event,
  ) {
    final date = event.startDate == null
        ? ''
        : MaterialLocalizations.of(
            context,
          ).formatShortDate(event.startDate!.toLocal());
    return CheckboxListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 8, end: 16),
      value: _selectedEventIds.contains(event.id),
      title: Text(
        event.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(
          context,
        ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
      ),
      subtitle: date.isEmpty
          ? null
          : Text(date, style: Theme.of(context).textTheme.bodySmall),
      onChanged: _submitting
          ? null
          : (selected) => setState(() {
              if (selected == true) {
                _selectedEventIds.add(event.id);
              } else {
                _selectedEventIds.remove(event.id);
              }
              _eventSelectionError = false;
            }),
    );
  }

  Widget _sentInvitationTile(
    BuildContext context,
    AppLocalizations loc,
    CalendarShareInvitation item,
  ) {
    final canManage = item.isPending || item.isAccepted;
    if (!canManage) {
      return Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 8),
            leading: _directionIcon(context, Icons.upload_outlined),
            title: Text(item.invitedEmail, overflow: TextOverflow.ellipsis),
            subtitle: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _statusChip(context, loc, item.status),
            ),
          ),
          const Divider(height: 1),
        ],
      );
    }
    final isExpanded = _expandedSentInvitationIds.contains(item.id);
    return ExpansionTile(
      key: PageStorageKey('calendar-share-${item.id}'),
      tilePadding: const EdgeInsetsDirectional.only(start: 12, end: 8),
      childrenPadding: const EdgeInsetsDirectional.only(start: 8, end: 8),
      leading: _directionIcon(context, Icons.upload_outlined),
      title: Text(item.invitedEmail, overflow: TextOverflow.ellipsis),
      subtitle: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _statusChip(context, loc, item.status),
            if (item.wholeCalendar)
              Text(loc.calendarWholeShare)
            else
              Tooltip(
                message: loc.calendarShareEvents,
                child: Text(
                  MaterialLocalizations.of(
                    context,
                  ).formatDecimal(item.eventCount),
                ),
              ),
          ],
        ),
      ),
      onExpansionChanged: (expanded) => setState(() {
        if (expanded) {
          _expandedSentInvitationIds.add(item.id);
        } else {
          _expandedSentInvitationIds.remove(item.id);
        }
      }),
      children: isExpanded
          ? [
              if (!item.wholeCalendar) _sentInvitationEvents(loc, item),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: _submitting
                      ? null
                      : () => _confirmAndRun(
                          context: context,
                          title: loc.calendarCancelAllShares,
                          subject: item.invitedEmail,
                          action: () => item.wholeCalendar
                              ? widget.service.revokeEditor(item.id)
                              : widget.service.revoke(item.id),
                        ),
                  icon: const Icon(Icons.link_off),
                  label: Text(loc.calendarCancelAllShares),
                ),
              ),
            ]
          : const [],
    );
  }

  Widget _sentInvitationEvents(
    AppLocalizations loc,
    CalendarShareInvitation item,
  ) {
    final empty = Padding(
      padding: const EdgeInsets.all(12),
      child: Text(loc.calendarNoSharedEvents),
    );
    if (item.eventCount == 0) return empty;
    final read = _sentEventReads.putIfAbsent(
      item.id,
      () =>
          _SentEventPageState(widget.service.loadSentInvitationEvents(item.id)),
    );
    return FutureBuilder<SharedCalendarEventPage>(
      future: read.initial,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LinearProgressIndicator();
        }
        if (snapshot.hasError) {
          return TextButton.icon(
            onPressed: () => setState(() => _sentEventReads.remove(item.id)),
            icon: const Icon(Icons.refresh),
            label: Text(loc.retry),
          );
        }
        final page = read.appended ?? snapshot.data;
        if (page == null || page.events.isEmpty) return empty;
        final events = page.events;
        final dates = MaterialLocalizations.of(context);
        return Column(
          children: [
            for (final event in events)
              ListTile(
                dense: true,
                title: Text(
                  event.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: event.startDate == null
                    ? null
                    : Text(dates.formatShortDate(event.startDate!.toLocal())),
                trailing: IconButton(
                  tooltip: loc.calendarCancelSingleShare,
                  onPressed: _submitting || _silentlyRefreshing
                      ? null
                      : () => _confirmAndRun(
                          context: context,
                          title: loc.calendarCancelSingleShare,
                          subject: event.name,
                          action: () => widget.service.removeSharedEvent(
                            invitationId: item.id,
                            eventId: event.eventId,
                          ),
                        ),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ),
            if (read.loading)
              const LinearProgressIndicator()
            else if (page.next != null)
              TextButton(
                onPressed: _submitting || _silentlyRefreshing
                    ? null
                    : () => _loadMoreSentEvents(item.id, read, page),
                child: Text(read.failed ? loc.retry : loc.clickHereToSeeMore),
              ),
          ],
        );
      },
    );
  }

  Future<void> _loadMoreSentEvents(
    String invitationId,
    _SentEventPageState read,
    SharedCalendarEventPage page,
  ) async {
    final cursor = page.next;
    if (cursor == null || read.loading) return;
    final auth = context.read<ControllerAuth>();
    final account = auth.currentAccount;
    final revision = auth.personalDataRevision;
    bool current() =>
        mounted &&
        identical(_sentEventReads[invitationId], read) &&
        auth.currentAccount == account &&
        auth.personalDataRevision == revision;
    setState(() {
      read.loading = true;
      read.failed = false;
    });
    try {
      final next = await widget.service.loadSentInvitationEvents(
        invitationId,
        after: cursor,
      );
      if (!current()) return;
      if (next.next == cursor) {
        throw const FormatException('Calendar share cursor did not advance');
      }
      final eventsById = {
        for (final event in page.events) event.eventId: event,
        for (final event in next.events) event.eventId: event,
      };
      setState(
        () => read.appended = SharedCalendarEventPage(
          events: List.unmodifiable(eventsById.values),
          next: next.next,
        ),
      );
    } catch (_) {
      if (current()) setState(() => read.failed = true);
    } finally {
      if (current()) setState(() => read.loading = false);
    }
  }

  Widget _receivedInvitationTile(
    BuildContext context,
    AppLocalizations loc,
    CalendarShareInvitation item,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ListTile(
        contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 8),
        leading: _directionIcon(context, Icons.download_outlined),
        title: Text(item.sharedBy, overflow: TextOverflow.ellipsis),
        subtitle: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Wrap(
            spacing: 8,
            children: [
              _statusChip(context, loc, item.status),
              if (item.wholeCalendar) Text(loc.calendarWholeShare),
            ],
          ),
        ),
      ),
      if (item.isPending || item.isAccepted)
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: 56,
            end: 8,
            bottom: 8,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.end,
              children: [
                if (item.isPending) ...[
                  TextButton(
                    onPressed: _submitting
                        ? null
                        : () => _confirmAndRun(
                            context: context,
                            title: loc.calendarInvitationDecline,
                            subject: item.sharedBy,
                            action: () => _respond(item, accept: false),
                          ),
                    child: AdaptiveButtonLabel(loc.calendarInvitationDecline),
                  ),
                  FilledButton(
                    onPressed: _submitting
                        ? null
                        : () => _run(
                            () => _respond(item, accept: true),
                            successMessage: loc.calendarSharingUpdated,
                          ),
                    child: AdaptiveButtonLabel(loc.calendarInvitationAccept),
                  ),
                ] else
                  TextButton(
                    onPressed: _submitting
                        ? null
                        : () => _confirmAndRun(
                            context: context,
                            title: loc.calendarStopReceiving,
                            subject: item.sharedBy,
                            action: () => _respond(item, accept: false),
                          ),
                    child: Text(loc.calendarStopReceiving),
                  ),
              ],
            ),
          ),
        ),
      const Divider(height: 1),
    ],
  );

  Future<void> _respond(CalendarShareInvitation item, {required bool accept}) =>
      item.wholeCalendar
      ? widget.service.respondToEditor(item.id, accept: accept)
      : widget.service.respond(invitationId: item.id, accept: accept);

  Future<void> _confirmAndRun({
    required BuildContext context,
    required String title,
    required String subject,
    required Future<void> Function() action,
  }) async {
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(subject),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(loc.confirm),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _run(action, successMessage: loc.calendarSharingUpdated);
    }
  }

  Set<String> _splitEmails(String value) => value
      .split(RegExp(r'[,;\s]+'))
      .map(normalizeText)
      .where((email) => email.isNotEmpty)
      .toSet();

  Widget _emailChips(BuildContext context) => ValueListenableBuilder(
    valueListenable: _emailsController,
    builder: (context, value, _) {
      final emails = _splitEmails(value.text);
      if (emails.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: emails
              .map(
                (email) => ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 250),
                  child: InputChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onDeleted: _submitting
                        ? null
                        : () {
                            emails.remove(email);
                            final text = emails.join(', ');
                            _emailsController.value = TextEditingValue(
                              text: text,
                              selection: TextSelection.collapsed(
                                offset: text.length,
                              ),
                            );
                          },
                  ),
                ),
              )
              .toList(),
        ),
      );
    },
  );

  Widget _directionIcon(BuildContext context, IconData icon) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: .65),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 20, color: colors.onPrimaryContainer),
    );
  }

  Widget _statusChip(
    BuildContext context,
    AppLocalizations loc,
    String status,
  ) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = switch (status) {
      'accepted' => (
        colors.primaryContainer.withValues(alpha: .7),
        colors.onPrimaryContainer,
      ),
      'declined' => (
        colors.errorContainer.withValues(alpha: .65),
        colors.onErrorContainer,
      ),
      'revoked' => (colors.surfaceContainerHighest, colors.onSurfaceVariant),
      _ => (
        colors.tertiaryContainer.withValues(alpha: .7),
        colors.onTertiaryContainer,
      ),
    };
    return Container(
      margin: const EdgeInsets.only(top: 5),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _statusLabel(loc, status),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text, {int? count}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            if (count != null)
              Container(
                constraints: const BoxConstraints(minWidth: 28),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.secondaryContainer.withValues(alpha: .7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _emptySection(BuildContext context, String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    decoration: BoxDecoration(
      color: Theme.of(
        context,
      ).colorScheme.surfaceContainerLowest.withValues(alpha: .5),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _expandableSection({
    required BuildContext context,
    required String title,
    required int count,
    required List<Widget> children,
    bool initiallyExpanded = false,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.surfaceContainerLowest.withValues(alpha: .55),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsetsDirectional.only(start: 16, end: 12),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        title: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Container(
              constraints: const BoxConstraints(minWidth: 28),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: colors.secondaryContainer.withValues(alpha: .7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('$count', textAlign: TextAlign.center),
            ),
          ],
        ),
        children: children,
      ),
    );
  }

  String _statusLabel(AppLocalizations loc, String status) => switch (status) {
    'accepted' => loc.calendarInvitationAccepted,
    'declined' => loc.calendarInvitationDeclined,
    'revoked' => loc.calendarInvitationRevoked,
    _ => loc.calendarInvitationPending,
  };
}
