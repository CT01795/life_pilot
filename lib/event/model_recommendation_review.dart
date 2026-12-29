class RecommendationReport {
  RecommendationReport.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      itemId = row['item_id'] as String,
      kind = row['kind'] as String,
      reason = row['reason'] as String,
      label = row['label'] as String,
      reportedAt = DateTime.parse(row['created_at'] as String);

  final String id, itemId, kind, reason, label;
  final DateTime reportedAt;
  bool get isEvent => kind == 'event';

  bool matchesContent(RecommendationReport other) =>
      kind == other.kind && itemId == other.itemId;
}

class RecommendationReportPage {
  RecommendationReportPage.fromJson(List<dynamic> values)
    : rows = List.unmodifiable(
        values
            .take(pageSize)
            .map(
              (row) =>
                  RecommendationReport.fromJson(row as Map<String, dynamic>),
            ),
      ),
      hasMore = values.length > pageSize;

  // The server returns one extra row to signal whether another page exists.
  static const pageSize = 50;
  final List<RecommendationReport> rows;
  final bool hasMore;
}

class RecommendationReportDetail {
  RecommendationReportDetail.fromJson(Map<String, dynamic> row)
    : name = row['name'] as String?,
      description = row['description'] as String?,
      account = row['account'] as String?,
      url = row['url'] as String?,
      cover = row['cover'] as String?,
      authorId = row['author_id'] as String?,
      version = row['review_version'] as String?,
      suspended = row['suspended'] == true,
      subEvents = List.unmodifiable(
        (row['sub_events'] as List? ?? []).whereType<Map>().map(
          (event) => (
            name: event['name']?.toString() ?? '',
            description: event['description']?.toString() ?? '',
          ),
        ),
      );

  final String? name, description, account, url, cover, authorId, version;
  final bool suspended;
  final List<({String name, String description})> subEvents;
}

enum RecommendationReviewResult {
  saved,
  versionChanged,
  reuseRequired,
  unavailable,
  failed,
  obsolete,
}
