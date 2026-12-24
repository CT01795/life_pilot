import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/subscription/controller_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/controller_date_cleanup_refresh.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/model_subscription_cleanup_preview.dart';
import 'package:life_pilot/subscription/repository_personal_date_cleanup.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/service_subscription.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

class SubscriptionDataCleanup extends StatefulWidget {
  const SubscriptionDataCleanup({
    super.key,
    this.service,
    this.dateRepository = const RepositoryPersonalDateCleanup(),
    this.dateOnly = false,
    this.offlineController,
    this.onOfflineCommitted,
    this.prepareOfflineRefresh,
    this.embedded = false,
  }) : assert(offlineController == null || dateOnly);
  final ServiceSubscription? service;
  final RepositoryPersonalDateCleanup dateRepository;
  final bool dateOnly;
  final ControllerPersonalDateCleanup? offlineController;
  final void Function(Set<PersonalCleanupModule>)? onOfflineCommitted;
  final DateCleanupRefresh Function()? prepareOfflineRefresh;
  final bool embedded;

  @override
  State<SubscriptionDataCleanup> createState() =>
      _SubscriptionDataCleanupState();
}

class _DateCleanupPreviewDialog extends StatefulWidget {
  const _DateCleanupPreviewDialog({
    required this.attempt,
    required this.dateLabel,
    required this.moduleLabels,
    required this.storageLabel,
    required this.changed,
  });

  final PersonalDateCleanupAttempt attempt;
  final String dateLabel, storageLabel;
  final List<String> moduleLabels;
  final bool changed;

  @override
  State<_DateCleanupPreviewDialog> createState() =>
      _DateCleanupPreviewDialogState();
}

typedef _CleanupPreviewRead = ({
  PersonalDateCleanupPreview? preview,
  Object? error,
});

class _DateCleanupPreviewDialogState extends State<_DateCleanupPreviewDialog> {
  late Future<_CleanupPreviewRead> _preview = _read();

  Future<_CleanupPreviewRead> _read() async {
    try {
      return (preview: await widget.attempt.preview(), error: null);
    } catch (error) {
      return (preview: null, error: error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final format = MaterialLocalizations.of(context).formatDecimal;
    return FutureBuilder<_CleanupPreviewRead>(
      future: _preview,
      builder: (context, snapshot) {
        final ready = snapshot.connectionState == ConnectionState.done;
        final preview = ready ? snapshot.data?.preview : null;
        final error = ready ? snapshot.data?.error : null;
        return AlertDialog(
          backgroundColor: notebookPaper(context),
          title: Text(loc.dataCleanupByDate),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CleanupNotebookCard(
                tone: DashboardNotebookTone.sage,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CleanupFact(loc.dataStorageTitle, widget.storageLabel),
                    const SizedBox(height: 8),
                    _CleanupFact(loc.dataCleanupBeforeDate, widget.dateLabel),
                    Text(loc.dataCleanupCutoffExcluded),
                    const SizedBox(height: 12),
                    Text(
                      loc.dataCleanupChooseModules,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final label in widget.moduleLabels)
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(label),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (widget.changed) ...[
                _CleanupNotebookCard(
                  tone: DashboardNotebookTone.honey,
                  child: Text(loc.dataCleanupDateChanged),
                ),
                const SizedBox(height: 12),
              ],
              if (!ready)
                const LinearProgressIndicator()
              else if (error != null)
                Text(
                  error.toString().contains('PGRST202')
                      ? loc.dataCleanupDateUnavailable
                      : loc.dataCleanupPreviewFailed,
                )
              else if (preview != null && preview.hasChanges) ...[
                _CleanupNotebookCard(
                  tone: DashboardNotebookTone.clay,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CleanupFact(
                        loc.dataCleanupRecordsRemoved,
                        format(preview.reclaimed),
                      ),
                      const SizedBox(height: 8),
                      _CleanupFact(
                        loc.dataCleanupMonthlyRollups,
                        format(preview.monthly),
                      ),
                      if (preview.monthly > 0) ...[
                        const SizedBox(height: 4),
                        Text(loc.dataCleanupMonthlyRollupHint),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        loc.dataCleanupIrreversible,
                        style: TextStyle(color: colors.error),
                      ),
                      if (widget.attempt.modules.contains(
                        PersonalCleanupModule.games,
                      ))
                        Text(loc.dataCleanupGameProgressWarning),
                    ],
                  ),
                ),
              ] else
                Text(loc.dataCleanupDateNothing),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(loc.cancel),
            ),
            if (error != null)
              FilledButton(
                onPressed: () {
                  final next = _read();
                  setState(() {
                    _preview = next;
                  });
                },
                child: Text(loc.retry),
              )
            else if (preview != null && preview.hasChanges)
              FilledButton(
                onPressed: () => Navigator.pop(context, preview),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                ),
                child: Text(loc.dataCleanupConfirmTitle),
              ),
          ],
        );
      },
    );
  }
}

class _CleanupFact extends StatelessWidget {
  const _CleanupFact(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      Text(value, style: Theme.of(context).textTheme.titleMedium),
    ],
  );
}

class _CleanupNotebookCard extends StatelessWidget {
  const _CleanupNotebookCard({required this.tone, required this.child});
  final DashboardNotebookTone tone;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ink = tone.accent(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: .08),
        border: Border.all(color: ink.withValues(alpha: .24)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class _SubscriptionDataCleanupState extends State<SubscriptionDataCleanup> {
  final _email = TextEditingController();
  bool _busy = false;

  String _moduleLabel(AppLocalizations loc, PersonalCleanupModule module) =>
      switch (module) {
        PersonalCleanupModule.calendar => loc.personalEvent,
        PersonalCleanupModule.memories => loc.memoryTrace,
        PersonalCleanupModule.games => loc.dataCleanupGameHistory,
        PersonalCleanupModule.accounting => loc.accountRecords,
        PersonalCleanupModule.points => loc.pointsRecord,
      };

  Future<PersonalDateCleanupPreview?> _reviewDateCleanup(
    ControllerPersonalDateCleanup controller,
    PersonalDateCleanupAttempt attempt,
    AppLocalizations loc,
    RouteViewScope scope,
  ) async {
    final label = MaterialLocalizations.of(
      context,
    ).formatFullDate(attempt.cutoff);
    final labels = PersonalCleanupModule.values
        .where(attempt.modules.contains)
        .map((module) => _moduleLabel(loc, module))
        .toList(growable: false);
    final storage = controller.storage == DataStorageLocation.local
        ? loc.dataStorageLocal
        : loc.dataStorageCloud;
    var changed = false;
    while (mounted && controller.isCurrent) {
      final preview = await showProtectedDialog<PersonalDateCleanupPreview>(
        context: context,
        scope: scope,
        builder: (_) => _DateCleanupPreviewDialog(
          attempt: attempt,
          dateLabel: label,
          moduleLabels: labels,
          storageLabel: storage,
          changed: changed,
        ),
      );
      if (preview == null || !mounted || !controller.isCurrent) return null;
      try {
        return await attempt.confirm(preview);
      } on PersonalDateCleanupPreviewChanged {
        changed = true;
      }
    }
    return null;
  }

  Future<Set<PersonalCleanupModule>?> _selectModules(
    AppLocalizations loc,
    ControllerPersonalDateCleanup controller,
    RouteViewScope scope,
  ) {
    final selected = <PersonalCleanupModule>{};
    return showProtectedDialog<Set<PersonalCleanupModule>>(
      context: context,
      scope: scope,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(loc.dataCleanupChooseModules),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final module in controller.allowedModules)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_moduleLabel(loc, module)),
                  value: selected.contains(module),
                  onChanged: (value) => update(() {
                    if (value == true) {
                      selected.add(module);
                    } else {
                      selected.remove(module);
                    }
                  }),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(loc.cancel),
            ),
            FilledButton(
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.pop(
                      dialog,
                      Set<PersonalCleanupModule>.unmodifiable(selected),
                    ),
              child: Text(loc.continueLabel),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDateCleanup() async {
    if (_busy) return;
    final offline = widget.offlineController;
    final auth = offline == null ? context.read<ControllerAuth>() : null;
    final notifications = context.read<ControllerNotification?>();
    final controller =
        offline ?? ControllerPersonalDateCleanup(auth!, widget.dateRepository);
    if (!controller.isCurrent) return;
    final scope = (
      changes: controller.changes,
      isCurrent: () => mounted && controller.isCurrent,
    );
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final prepareOfflineRefresh = widget.prepareOfflineRefresh;
    final offlineCommitted = widget.onOfflineCommitted;
    final today = DateUtils.dateOnly(DateTime.now());
    setState(() => _busy = true);
    try {
      final date = await showScopedDatePicker(
        context: context,
        initialDate: DateTime(today.year, today.month, 1),
        firstDate: DateTime(1900),
        lastDate: today,
        helpText: loc.dataCleanupByDate,
        scope: scope,
      );
      if (date == null || !mounted || !controller.isCurrent) return;
      final modules = await _selectModules(loc, controller, scope);
      if (modules == null || !mounted || !controller.isCurrent) return;
      final attempt = controller.prepare(date, modules);
      final result = await _reviewDateCleanup(controller, attempt, loc, scope);
      if (result == null || !controller.isCurrent) return;
      final changed =
          result.changedModules ??
          modules
              .where(
                (module) =>
                    module != PersonalCleanupModule.calendar ||
                    result.calendarIds.isNotEmpty,
              )
              .toSet();
      final revision = auth?.invalidateAfterDateCleanup(changed);
      if (offline != null) offlineCommitted?.call(changed);
      bool current() =>
          controller.sameAccountAndStorage &&
          (auth == null ||
              (!auth.accountVerificationBlocked &&
                  auth.personalDataRevision == revision));
      final followUp = ControllerDateCleanupFollowUp(
        changed,
        notifications == null || kIsWeb ? const [] : result.calendarIds,
      );
      final refresh =
          auth?.prepareDateCleanupRefresh() ??
          prepareOfflineRefresh?.call() ??
          (_) async => const <PersonalCleanupModule>{};
      Future<void> finishCleanup() async {
        final performed = await followUp.run(
          refresh: refresh,
          isCurrent: current,
          initializeReminders: () async {
            await notifications?.initialize();
          },
          listReminders: notifications?.pendingReminderEventIds,
          cancelReminder: (id) async =>
              (await notifications?.cancelAllEventReminders(
                eventId: id,
              ))?.success ??
              false,
        );
        if (!performed) return;
        if (!current() || messenger == null || !messenger.mounted) return;
        final done = loc.dataCleanupDateDone(result.reclaimed, result.monthly);
        messenger.showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(done),
                if (followUp.hasReminderFailures)
                  Text(loc.dataCleanupRemindersFailed),
                if (followUp.hasRefreshFailures)
                  Text(loc.dataCleanupRefreshFailed),
              ],
            ),
            action: followUp.hasReminderFailures || followUp.hasRefreshFailures
                ? SnackBarAction(label: loc.retry, onPressed: finishCleanup)
                : null,
          ),
        );
      }

      await finishCleanup();
    } catch (error) {
      if (mounted && controller.isCurrent) {
        final message = error.toString();
        final label = message.contains('PGRST202')
            ? loc.dataCleanupDateUnavailable
            : loc.dataCleanupFailed;
        messenger?.showSnackBar(SnackBar(content: Text(label)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_busy) return;
    final auth = context.read<ControllerAuth>();
    final account = auth.currentAccount;
    if (account == null) return;
    final storage = auth.preferredStorage;
    final administrator = auth.isSysAdmin;
    bool current() =>
        mounted &&
        auth.currentAccount == account &&
        auth.preferredStorage == storage &&
        auth.isSysAdmin == administrator;
    final service = widget.service ?? ServiceSubscription();
    final loc = AppLocalizations.of(context)!;
    final isLocal = auth.preferredStorage == DataStorageLocation.local;
    final target = auth.isSysAdmin && _email.text.trim().isNotEmpty
        ? _email.text.trim()
        : null;
    setState(() => _busy = true);
    try {
      final preview = isLocal
          ? const <SubscriptionCleanupPreview>[]
          : await service.fetchCleanupPreview(email: target);
      if (!current()) return;
      final overages = preview.where((row) => row.excess > 0).toList();
      final mode = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(loc.dataCleanupTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isLocal
                      ? loc.dataCleanupLocalExplanation
                      : loc.dataCleanupCloudExplanation,
                ),
                if (!isLocal && overages.isEmpty) ...[
                  Gaps.h12,
                  Text(loc.dataCleanupNoOverage),
                ],
                for (final row in overages) ...[
                  Gaps.h8,
                  Text(
                    loc.subscriptionOverageItem(
                      _resourceName(loc, row.resource),
                      row.used,
                      row.quota,
                      row.excess,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(loc.cancel),
            ),
            if (!isLocal && overages.isNotEmpty)
              OutlinedButton(
                onPressed: () => Navigator.pop(dialogContext, 'excess'),
                child: Text(loc.dataCleanupExcess),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, 'all'),
              child: Text(loc.dataCleanupAll),
            ),
          ],
        ),
      );
      if (mode == null || !current()) return;
      final confirmed =
          await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: Text(loc.dataCleanupConfirmTitle),
              content: Text(
                mode == 'excess'
                    ? loc.dataCleanupExcessConfirm
                    : loc.dataCleanupAllConfirm,
              ),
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
          ) ??
          false;
      if (!confirmed || !current()) return;
      if (isLocal) {
        await LocalDataStore.instance.deleteAllRecords(owner: account);
      } else {
        await service.cleanupData(email: target, mode: mode);
      }
      if (!current()) return;
      await auth.refreshAfterPersonalDataCleanup();
      if (!current()) return;
      AppNavigator.showSnackBar(loc.dataCleanupSuccess);
    } catch (error) {
      if (current()) {
        AppNavigator.showErrorBar('${loc.dataCleanupFailed}\n$error');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = widget.offlineController == null
        ? context.watch<ControllerAuth>()
        : null;
    final loc = AppLocalizations.of(context)!;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.embedded)
          Text(
            loc.dataCleanupTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        if (!widget.dateOnly &&
            auth?.isSysAdmin == true &&
            auth?.preferredStorage == DataStorageLocation.cloud) ...[
          Gaps.h12,
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: loc.dataCleanupTargetEmail,
              prefixIcon: const Icon(Icons.person_search_outlined),
            ),
          ),
        ],
        Gaps.h12,
        if (!widget.dateOnly)
          OutlinedButton.icon(
            onPressed: _busy ? null : _open,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cleaning_services_outlined),
            label: Text(loc.dataCleanupAction),
          ),
        Gaps.h8,
        OutlinedButton.icon(
          onPressed:
              _busy ||
                  auth?.isAnonymous == true ||
                  widget.offlineController?.isCurrent == false
              ? null
              : _openDateCleanup,
          icon: const Icon(Icons.date_range_outlined),
          label: Text(loc.dataCleanupByDate),
        ),
      ],
    );
    return widget.embedded
        ? content
        : Card(
            child: Padding(padding: const EdgeInsets.all(16), child: content),
          );
  }
}

String _resourceName(AppLocalizations loc, String value) => switch (value) {
  'calendar_events' => loc.personalEvent,
  'accounting_detail' => loc.accountRecords,
  'point_record_detail' => loc.pointsRecord,
  'memory_trace' => loc.memoryTrace,
  'game_questions' => loc.game,
  'calendar_shares' => loc.calendarSharing,
  _ => value,
};
