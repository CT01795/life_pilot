import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_account_form.dart';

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

Future<bool?> showLedgerAccountIdentityEditor(
  BuildContext context, {
  required String name,
  required String category,
  required bool points,
  required Future<void> Function(LedgerAccountDraft) onSave,
}) => showDialog<bool>(
  context: context,
  builder: (_) => WidgetsLedgerAccountForm(
    initialName: name,
    category: ModelLedgerAccountCategory.normalize(category),
    isPoints: points,
    editCategory: true,
    editing: true,
    onSave: onSave,
  ),
);

Future<bool> confirmLedgerRecordDeletion(
  BuildContext context, {
  bool recalculatesTotals = true,
}) async {
  final loc = AppLocalizations.of(context)!;
  return await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(loc.confirmDelete),
          content: recalculatesTotals
              ? Text(loc.subscriptionDeleteRecordHint)
              : null,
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

Future<XFile?> pickLedgerAccountImage() => ImagePicker().pickImage(
  source: ImageSource.gallery,
  maxWidth: 512,
  maxHeight: 512,
  imageQuality: 75,
);

Future<String?> chooseLedgerAccountCurrency(BuildContext context) {
  final loc = AppLocalizations.of(context)!;
  return showDialog<String>(
    context: context,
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
    required this.isCurrent,
    required this.save,
    required this.refresh,
  });

  final bool Function() isCurrent;
  final Future<bool> Function(String) save;
  final Future<void> Function() refresh;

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
    if (_picking || _busy || !action.isCurrent()) return;
    final messenger = ScaffoldMessenger.of(context);
    final loc = AppLocalizations.of(context)!;
    _picking = true;
    try {
      final currency = await chooseLedgerAccountCurrency(context);
      if (currency == null || !mounted || !action.isCurrent()) return;
      final attempt = ++_attempt;
      bool current() => mounted && attempt == _attempt && action.isCurrent();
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
      if (mounted && action.isCurrent()) {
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

Future<bool> confirmLedgerAccountDeletion(
  BuildContext context,
  String name,
) async {
  final loc = AppLocalizations.of(context)!;
  return await showDialog<bool>(
        context: context,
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
  required bool Function() isCurrent,
  required Future<void> Function() remove,
}) async {
  if (!isCurrent() || !await confirmLedgerAccountDeletion(context, name)) {
    return false;
  }
  if (!context.mounted || !isCurrent()) return false;
  try {
    await remove();
    return true;
  } catch (_) {
    if (context.mounted && isCurrent()) {
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.deleteError)));
    }
    return false;
  }
}
