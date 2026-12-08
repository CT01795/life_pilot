enum LedgerAccountFooter {
  hidden,
  more,
  loading,
  retry,
  exhausted;

  static LedgerAccountFooter fromPage({
    required bool hasRows,
    required bool readingFirstPage,
    required bool hasMore,
    required bool requestedMore,
    required bool readingMore,
    required bool appendFailed,
  }) {
    if (!hasRows || readingFirstPage) return hidden;
    if (readingMore) return loading;
    if (appendFailed) return retry;
    if (hasMore) return more;
    return requestedMore ? exhausted : hidden;
  }
}
