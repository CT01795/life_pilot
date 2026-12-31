class PublicEventRefreshStatus {
  const PublicEventRefreshStatus({
    required this.updated,
    required this.running,
  });

  final bool updated;
  final bool running;
}

class PublicEventRefreshSummary {
  const PublicEventRefreshSummary({
    required this.attempted,
    required this.successful,
    required this.failed,
    this.sources = const [],
  });

  const PublicEventRefreshSummary.empty()
    : attempted = 0,
      successful = 0,
      failed = 0,
      sources = const [];

  final int attempted;
  final int successful;
  final int failed;
  final List<PublicEventSourceResult> sources;

  bool get hasAttempts => attempted > 0;

  /// A refresh is only complete when at least half of the attempted sources
  /// succeeded. Exactly 50% is accepted; anything lower remains retryable.
  bool get hasSufficientSuccess => hasAttempts && successful * 2 >= attempted;
}

class PublicEventSourceResult {
  const PublicEventSourceResult({
    required this.url,
    required this.fetched,
    required this.inserted,
    required this.duplicates,
    required this.rejected,
    required this.failed,
  });

  final String url;
  // Null means the fetch never produced a parsable list, not an empty list.
  final int? fetched;
  final int inserted, duplicates, rejected;
  final bool failed;

  // A lost response can conceal a committed batch. Count unconfirmed rows,
  // without claiming they definitely failed or discarding earlier batches.
  int? get unconfirmedRows =>
      fetched == null ? null : fetched! - inserted - duplicates - rejected;
}

enum PublicEventRefreshExecution {
  performed,
  alreadyUpdated,
  running,
  noEligibleSources,
}
