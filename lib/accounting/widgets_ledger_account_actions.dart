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
