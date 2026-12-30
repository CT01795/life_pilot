typedef DashboardLedgerRow = ({String description, String? group, num value});

typedef DashboardLedgerStatus = ({bool loading, bool failed});

/// Personal ledger data only; shared ledgers supply their own preview.
typedef DashboardLedgerCardState = ({
  String? accountId,
  String currency,
  num? today,
  num? total,
  Object? summaryRevision,
  DashboardLedgerStatus summary,
  DashboardLedgerStatus preview,
  bool previewReady,
  List<DashboardLedgerRow> rows,
});
