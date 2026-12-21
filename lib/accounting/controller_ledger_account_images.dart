import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/accounting/repository_account_image.dart';
import 'package:life_pilot/auth/controller_auth.dart';

typedef LedgerAccountImages = ({
  Future<Uint8List?> Function() thumbnail,
  Future<Uint8List?> Function() original,
  Future<void> Function(XFile, bool Function()) save,
});

LedgerAccountImages ownedLedgerAccountImages({
  required ControllerAuth? auth,
  required String table,
  required String accountId,
  required int revision,
  required bool Function() isCurrent,
  required Future<void> Function(XFile, bool Function()) save,
}) {
  final owner = auth?.currentAccount;
  final storage = auth?.preferredStorage;
  bool current() =>
      isCurrent() &&
      auth?.currentAccount == owner &&
      auth?.preferredStorage == storage;
  Future<Uint8List?> read(bool thumbnail) async {
    if (!current() || owner == null || storage == null) return null;
    return const RepositoryAccountImage().read(
      table: table,
      accountId: accountId,
      owner: owner,
      storage: storage,
      thumbnail: thumbnail,
      freshThumbnail: thumbnail && revision != 0,
      isCurrent: current,
    );
  }

  return (
    thumbnail: () => read(true),
    original: () => read(false),
    save: (picked, isTargetCurrent) =>
        save(picked, () => current() && isTargetCurrent()),
  );
}
