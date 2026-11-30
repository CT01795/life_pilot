import 'package:life_pilot/accounting/service_ledger_sharing.dart';

/// Keeps a look-ahead marker without requiring its statistics.
class ControllerSharedLedgerOverview {
  ControllerSharedLedgerOverview(this.kind, {ServiceLedgerSharing? service})
    : _service = service ?? ServiceLedgerSharing();

  static const pageSize = 6;
  final LedgerKind kind;
  final ServiceLedgerSharing _service;

  /// Discard previously opened pages. They may contain revoked shares and
  /// should only be shown again after an authorized read of the new page.
  Future<List<Map<String, dynamic>>> refresh() => _service.overviewPage(
    kind,
    0,
    limit: pageSize + 1,
    visibleLimit: pageSize,
  );

  Future<List<Map<String, dynamic>>> next(
    List<Map<String, dynamic>> current,
  ) async {
    final hasMarker = current.isNotEmpty && current.last['share_id'] == null;
    final loaded = hasMarker ? current.take(current.length - 1) : current;
    final limit = hasMarker ? pageSize + 1 : pageSize;
    final nextRows = await _service.overviewPage(
      kind,
      loaded.length,
      limit: limit,
      visibleLimit: limit - 1,
    );
    final byId = {
      for (final row in [...loaded, ...nextRows]) row['share_id']: row,
    };
    return List.unmodifiable(byId.values);
  }

  Future<void> decline(String shareId) => _service.decline(shareId);
}
