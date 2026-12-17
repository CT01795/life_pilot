import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_pilot/accounting/model_account_thumbnail.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/graph.dart';
import 'package:life_pilot/utils/service/service_image_thumbnail.dart';

/// The two device modes share image decoding and derived-cover maintenance.
final class RepositoryLocalLedgerImage {
  const RepositoryLocalLedgerImage(this._store);

  final LocalDataStore _store;
  static final _jobs = Expando<Set<(String, String, String)>>();

  Future<Uint8List?> read({
    required String owner,
    required String resource,
    required String id,
    required bool thumbnail,
    required void Function() assertCurrent,
    OfflineProfile? profile,
    bool backfill = true,
  }) async {
    profile?.requireResource(resource);
    assertCurrent();
    final row = await _store.readOnlyRow(
      owner: owner,
      resource: resource,
      id: id,
    );
    assertCurrent();
    if (!ModelLedgerAccountCategory.isActive(row)) return null;
    final value = row![thumbnail ? 'thumbnail_base64' : 'master_graph_url'];
    if (value is! String || value.isEmpty || value.startsWith('http')) {
      return null;
    }
    final encoded = value.startsWith('data:') ? value.split(',').last : value;
    final bytes = await compute(decodeBase64InIsolate, encoded);
    assertCurrent();
    final previous = row['thumbnail_base64'];
    final previousEdge =
        ModelAccountThumbnail.longestEdge(
          previous is String ? previous : null,
        ) ??
        0;
    if (backfill &&
        !thumbnail &&
        bytes != null &&
        previousEdge < ModelAccountThumbnail.edge) {
      final active = _jobs[_store] ??= {};
      final key = (owner, resource, id);
      if (active.add(key)) {
        unawaited(() async {
          try {
            final cover = await encodeImageThumbnail(bytes);
            if (cover == null ||
                (ModelAccountThumbnail.longestEdge(cover) ?? 0) <= previousEdge) {
              return;
            }
            await _store.backfillLocalLedgerThumbnail(
              owner: owner,
              profile: profile,
              resource: resource,
              id: id,
              expectedImage: value,
              expectedThumbnail: previous,
              thumbnail: cover,
              assertCurrent: assertCurrent,
            );
          } catch (_) {
            // An optional cover cannot block reading the original.
          } finally {
            active.remove(key);
          }
        }());
      }
    }
    return bytes;
  }
}
