import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Only presents the picked photo and obtains consent. Persistence is delegated
/// to the account controller with the scope captured before opening the album.
Future<bool> runLedgerAccountImageChange(
  BuildContext context, {
  required String name,
  required RouteViewScope scope,
  required Future<void> Function(XFile, bool Function()) save,
  Future<XFile?> Function()? pick,
}) async {
  final route = ModalRoute.of(context);
  final loc = AppLocalizations.of(context)!;
  var saved = false;
  await runWithSourceRouteScope(context, scope, (scope) async {
    bool current() => scope.isCurrent() && route?.isCurrent != false;
    if (!current()) return;
    try {
      final picked = await (pick ?? _pickImage)();
      if (picked == null || !current()) return;
      final bytes = await picked.readAsBytes();
      if (!current()) return;
      // Reject damaged files before offering to replace the existing cover.
      final codec = await ui.instantiateImageCodec(bytes);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
      if (!context.mounted || !current()) return;
      final confirmed = await showProtectedDialog<bool>(
        context: context,
        scope: scope,
        builder: (dialog) => AccountImageDialog(
          name: name,
          title: loc.changeAccountImage,
          content: AccountImagePhoto(bytes: bytes),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(loc.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (scope.isCurrent()) Navigator.pop(dialog, true);
              },
              child: Text(loc.confirm),
            ),
          ],
        ),
      );
      if (confirmed != true || !current()) return;
      // Save the same bytes the user approved, without reopening the file.
      await save(
        XFile.fromData(bytes, name: picked.name, mimeType: picked.mimeType),
        current,
      );
      saved = current();
    } catch (_) {
      if (context.mounted && current()) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(loc.accountImageChangeFailed)));
      }
    }
  });
  return saved;
}

Future<XFile?> _pickImage() => ImagePicker().pickImage(
  source: ImageSource.gallery,
  maxWidth: 512,
  maxHeight: 512,
  imageQuality: 75,
);

class AccountImageDialog extends StatelessWidget {
  const AccountImageDialog({
    super.key,
    required this.name,
    required this.title,
    required this.content,
    required this.actions,
  });

  final String name, title;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final clay = DashboardNotebookTone.clay.accent(context);
    final theme = Theme.of(context);
    return AlertDialog(
      backgroundColor: notebookPaper(context),
      scrollable: true,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.photo_outlined, color: clay, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
            ],
          ),
          const SizedBox(height: 5),
          Text(name, style: theme.textTheme.titleLarge),
        ],
      ),
      content: SizedBox(width: 440, child: content),
      actions: actions,
    );
  }
}

class AccountImagePhoto extends StatelessWidget {
  const AccountImagePhoto({super.key, required this.bytes, this.errorBuilder});

  final Uint8List bytes;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .48,
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.memory(
        bytes,
        fit: BoxFit.contain,
        errorBuilder: errorBuilder,
      ),
    ),
  );
}
