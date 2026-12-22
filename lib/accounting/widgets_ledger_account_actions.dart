import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_account_form.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/enum.dart';

class LedgerAccountEditButton extends StatelessWidget {
  const LedgerAccountEditButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context)!.edit,
    icon: const Icon(Icons.edit_outlined),
    onPressed: onPressed,
  );
}

Future<bool> showLedgerAccountCreator(
  BuildContext context, {
  required bool points,
  required AccountCategory category,
  String? currency,
  required RouteViewScope scope,
  required Future<void> Function(LedgerAccountDraft) onSave,
}) async {
  final saved = await showProtectedDialog<bool>(
    context: context,
    scope: scope,
    builder: (_) => WidgetsLedgerAccountForm(
      isPoints: points,
      category: category,
      editCurrency: !points,
      currency: currency,
      onSave: (draft) async {
        if (!context.mounted || !scope.isCurrent()) {
          throw StateError('Account scope changed');
        }
        await onSave(draft);
      },
    ),
  );
  if (saved != true || !context.mounted || !scope.isCurrent()) return false;
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(content: Text(AppLocalizations.of(context)!.ledgerAccountCreated)),
  );
  return true;
}

Future<void> showLedgerAccountIdentityEditor(
  BuildContext context, {
  required String name,
  required String category,
  required bool points,
  required Future<({Future<bool>? refresh})> Function(LedgerAccountDraft)
  onSave,
  required RouteViewScope scope,
}) async {
  Future<bool>? refresh;
  final saved = await showProtectedDialog<bool>(
    context: context,
    scope: scope,
    builder: (_) => WidgetsLedgerAccountForm(
      initialName: name,
      category: ModelLedgerAccountCategory.normalize(category),
      isPoints: points,
      editing: true,
      onSave: (draft) async {
        if (!context.mounted || !scope.isCurrent()) {
          throw StateError('Account scope changed');
        }
        refresh = (await onSave(draft)).refresh;
      },
    ),
  );
  if (saved == true &&
      await refresh == false &&
      context.mounted &&
      scope.isCurrent()) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context)!.ledgerIdentityRefreshFailed,
        ),
      ),
    );
  }
}

Future<bool> _confirmLedgerRecordDeletion(
  BuildContext context, {
  required RouteViewScope scope,
}) async {
  final loc = AppLocalizations.of(context)!;
  return await showProtectedDialog<bool>(
        context: context,
        scope: scope,
        builder: (dialog) => AlertDialog(
          title: Text(loc.confirmDelete),
          content: Text(loc.subscriptionDeleteRecordHint),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(loc.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(loc.delete),
            ),
          ],
        ),
      ) ==
      true;
}

/// The removal callback reports only the write outcome. Any refresh failure
/// belongs to the list's retry state and must not invite a second deletion.
Future<bool> runLedgerRecordDeletion(
  BuildContext context, {
  required RouteViewScope scope,
  required Future<bool> Function() remove,
  String Function(Object)? errorMessage,
}) async {
  bool active() => context.mounted && scope.isCurrent();
  if (!active() ||
      !await _confirmLedgerRecordDeletion(context, scope: scope) ||
      !active()) {
    return false;
  }
  final loc = AppLocalizations.of(context)!;
  try {
    if (!await remove() || !active()) return false;
  } catch (error) {
    if (active()) {
      final message = errorMessage?.call(error) ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message.isEmpty ? loc.deleteError : message)),
      );
    }
    return false;
  }
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(loc.ledgerRecordDeleted)));
  return true;
}

Future<bool> runLedgerAccountImageChange({
  required bool Function() isCurrent,
  required Future<void> Function(XFile) save,
  Future<XFile?> Function()? pick,
}) async {
  if (!isCurrent()) return false;
  final image = await (pick ?? _pickLedgerAccountImage)();
  if (image == null || !isCurrent()) return false;
  await save(image);
  return isCurrent();
}

Future<XFile?> _pickLedgerAccountImage() => ImagePicker().pickImage(
  source: ImageSource.gallery,
  maxWidth: 512,
  maxHeight: 512,
  imageQuality: 75,
);

Future<String?> _chooseLedgerAccountCurrency(
  BuildContext context,
  RouteViewScope scope,
) {
  final loc = AppLocalizations.of(context)!;
  return showProtectedDialog<String>(
    context: context,
    scope: scope,
    builder: (dialog) => SimpleDialog(
      title: Text(loc.accountSwitchCurrency),
      children: [
        for (final currency in currencyList)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialog, currency),
            child: Text(currency),
          ),
      ],
    ),
  );
}

/// Keeps the picker and write scoped to the account displayed by this card.
class LedgerCurrencyActionButton extends StatefulWidget {
  const LedgerCurrencyActionButton({
    super.key,
    required this.save,
    required this.refresh,
    required this.scope,
  });

  final Future<bool> Function(String) save;
  final Future<void> Function() refresh;
  final RouteViewScope scope;

  @override
  State<LedgerCurrencyActionButton> createState() =>
      _LedgerCurrencyActionButtonState();
}

class _LedgerCurrencyActionButtonState
    extends State<LedgerCurrencyActionButton> {
  bool _busy = false;
  bool _picking = false;
  int _attempt = 0;

  Future<void> _choose() async {
    final action = widget;
    if (_picking || _busy || !action.scope.isCurrent()) return;
    final messenger = ScaffoldMessenger.of(context);
    final loc = AppLocalizations.of(context)!;
    _picking = true;
    try {
      final currency = await _chooseLedgerAccountCurrency(
        context,
        action.scope,
      );
      if (currency == null || !mounted || !action.scope.isCurrent()) {
        return;
      }
      final attempt = ++_attempt;
      bool current() =>
          mounted && attempt == _attempt && action.scope.isCurrent();
      setState(() => _busy = true);
      if (!await action.save(currency)) return;
      if (!current()) return;
      Future<void> refresh() async {
        if (!current()) return;
        try {
          await action.refresh();
        } catch (_) {
          if (current()) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(loc.ledgerCurrencyRefreshFailed),
                action: SnackBarAction(label: loc.retry, onPressed: refresh),
              ),
            );
          }
        }
      }

      await refresh();
    } catch (_) {
      if (mounted && action.scope.isCurrent()) {
        messenger.showSnackBar(
          SnackBar(content: Text(loc.ledgerCurrencySaveFailed)),
        );
      }
    } finally {
      _picking = false;
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context)!.accountSwitchCurrency,
    onPressed: _busy ? null : _choose,
    icon: _busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.currency_exchange),
  );
}

Future<bool> _confirmLedgerAccountDeletion(
  BuildContext context,
  String name,
  RouteViewScope scope,
) async {
  final loc = AppLocalizations.of(context)!;
  return await showProtectedDialog<bool>(
        context: context,
        scope: scope,
        builder: (dialog) => AlertDialog(
          content: Text(loc.accountDeleteConfirmation(name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(loc.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(loc.delete),
            ),
          ],
        ),
      ) ==
      true;
}

/// Only a rejected write receives a delete error. Read failures are presented
/// by the overview's existing retry, which never repeats the deletion.
Future<bool> runLedgerAccountDeletion(
  BuildContext context, {
  required String name,
  required Future<void> Function() remove,
  required RouteViewScope scope,
}) async {
  bool current() => context.mounted && scope.isCurrent();
  if (!current() ||
      !await _confirmLedgerAccountDeletion(context, name, scope)) {
    return false;
  }
  if (!current()) return false;
  try {
    await remove();
    return true;
  } catch (_) {
    if (current()) {
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.deleteError)));
    }
    return false;
  }
}
