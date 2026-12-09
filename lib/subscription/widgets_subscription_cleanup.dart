import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/subscription/controller_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/repository_personal_date_cleanup.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/service_subscription.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:provider/provider.dart';

class SubscriptionDataCleanup extends StatefulWidget {
  const SubscriptionDataCleanup({
    super.key,
    this.service,
    this.dateRepository = const RepositoryPersonalDateCleanup(),
    this.dateOnly = false,
  });
  final ServiceSubscription? service;
  final RepositoryPersonalDateCleanup dateRepository;
  final bool dateOnly;

  @override
  State<SubscriptionDataCleanup> createState() =>
      _SubscriptionDataCleanupState();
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

  Future<Set<PersonalCleanupModule>?> _selectModules(AppLocalizations loc) {
    final selected = <PersonalCleanupModule>{};
    return showDialog<Set<PersonalCleanupModule>>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(loc.dataCleanupChooseModules),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final module in PersonalCleanupModule.values)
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
    final auth = context.read<ControllerAuth>();
    final notifications = context.read<ControllerNotification?>();
    final controller = ControllerPersonalDateCleanup(
      auth,
      widget.dateRepository,
    );
    if (!controller.isCurrent) return;
    final loc = AppLocalizations.of(context)!;
    final today = DateUtils.dateOnly(DateTime.now());
    setState(() => _busy = true);
    try {
      final date = await showDatePicker(
        context: context,
        initialDate: DateTime(today.year, today.month, 1),
        firstDate: DateTime(1900),
        lastDate: today,
        helpText: loc.dataCleanupByDate,
      );
      if (date == null || !mounted || !controller.isCurrent) return;
      final modules = await _selectModules(loc);
      if (modules == null || !mounted || !controller.isCurrent) return;
      final label = MaterialLocalizations.of(context).formatFullDate(date);
      final selectedLabels = PersonalCleanupModule.values
          .where(modules.contains)
          .map((module) => _moduleLabel(loc, module))
          .join(' · ');
      final preview = await controller.run(date, modules: modules);
      if (!mounted || !controller.isCurrent) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(loc.dataCleanupByDate),
          scrollable: true,
          content: Text(
            !preview.hasChanges
                ? '$selectedLabels\n\n${loc.dataCleanupDateNothing}'
                : '$selectedLabels\n\n${loc.dataCleanupDatePreview(label, preview.reclaimed, preview.monthly, controller.storage == DataStorageLocation.local ? loc.dataStorageLocal : loc.dataStorageCloud)}'
                      '${modules.contains(PersonalCleanupModule.games) ? '\n\n${loc.dataCleanupGameProgressWarning}' : ''}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(loc.cancel),
            ),
            if (preview.hasChanges)
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(loc.confirm),
              ),
          ],
        ),
      );
      if (confirmed != true || !mounted || !controller.isCurrent) return;
      final result = await controller.run(
        date,
        modules: modules,
        confirmedToken: preview.token,
      );
      if (!controller.isCurrent) return;
      if (notifications != null && result.calendarIds.isNotEmpty) {
        try {
          await notifications.initialize();
          final pending = await notifications.pendingReminderEventIds();
          if (pending != null) {
            for (final id in result.calendarIds) {
              if (!controller.isCurrent) break;
              if (pending.contains(id)) {
                await notifications.cancelAllEventReminders(eventId: id);
              }
            }
          }
        } catch (_) {
          // Notification cleanup must not report the committed data deletion as failed.
        }
      }
      if (!controller.isCurrent) return;
      await auth.refreshAfterPersonalDataCleanup();
      if (mounted && controller.sameAccountAndStorage) {
        AppNavigator.showSnackBar(
          loc.dataCleanupDateDone(result.reclaimed, result.monthly),
        );
      }
    } catch (error) {
      if (mounted && controller.isCurrent) {
        final message = error.toString();
        AppNavigator.showErrorBar(
          message.contains('personal_date_cleanup_preview_changed')
              ? loc.dataCleanupDateChanged
              : message.contains('PGRST202')
              ? loc.dataCleanupDateUnavailable
              : loc.dataCleanupFailed,
        );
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
    final auth = context.watch<ControllerAuth>();
    final loc = AppLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              loc.dataCleanupTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (!widget.dateOnly &&
                auth.isSysAdmin &&
                auth.preferredStorage == DataStorageLocation.cloud) ...[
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
              onPressed: _busy || auth.isAnonymous ? null : _openDateCleanup,
              icon: const Icon(Icons.date_range_outlined),
              label: Text(loc.dataCleanupByDate),
            ),
          ],
        ),
      ),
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
