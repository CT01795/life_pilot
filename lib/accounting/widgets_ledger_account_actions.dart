import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';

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
