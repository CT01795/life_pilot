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
      hasSourceReview = row.containsKey('import_source'),
      importSource = row['import_source'] as String?,
      reuseCredit = row['reuse_credit'] as String?,
      acquisitionStatus = switch (row['acquisition_status']) {
        'verified' => RecommendationAcquisitionStatus.verified,
        'provisional_unverified' =>
          RecommendationAcquisitionStatus.provisionalUnverified,
        'not_allowed' => RecommendationAcquisitionStatus.notAllowed,
        _ => RecommendationAcquisitionStatus.unknown,
      },
      cover = row['cover'] as String?,
      hasRemoteCover =
          row['has_remote_cover'] == true ||
          isRemoteRecommendationCover(row['cover'] as String?),
      authorId = row['author_id'] as String?,
      version = row['review_version'] as String?,
      suspended = row['suspended'] == true,
      subEvents = List.unmodifiable(
        (row['sub_events'] as List? ?? []).whereType<Map>().map(
          (event) => (
            name: event['name']?.toString() ?? '',
            description: event['description']?.toString() ?? '',
            cover: event['master_graph_url'] as String?,
            url: event['master_url'] as String?,
          ),
        ),
      );

  final String? name, description, account, url, cover, authorId, version;
  final String? importSource, reuseCredit;
  final RecommendationAcquisitionStatus acquisitionStatus;
  final bool hasSourceReview;
  final bool suspended;
  final bool hasRemoteCover;
  final List<({String name, String description, String? cover, String? url})>
  subEvents;
}

enum RecommendationAcquisitionStatus {
  verified,
  provisionalUnverified,
  notAllowed,
  unknown,
}

bool isRemoteRecommendationCover(String? value) {
  final input = value?.trimLeft() ?? '';
  final prefix = input
      .substring(0, input.length < 8 ? input.length : 8)
      .toLowerCase();
  return prefix.startsWith('https://') || prefix.startsWith('http://');
}

String? recommendationInlineCover(String? value) =>
    isRemoteRecommendationCover(value) ? null : value;

enum RecommendationMaterial { body, cover, subEvents }

class RecommendationMaterialReview {
  RecommendationMaterialReview(Iterable<RecommendationMaterial> checks)
    : checks = Set.unmodifiable(checks);

  final Set<RecommendationMaterial> checks;
  bool get complete => checks.length == RecommendationMaterial.values.length;
  List<String> get wireChecks => [
    for (final item in checks)
      item == RecommendationMaterial.subEvents ? 'sub_events' : item.name,
  ];
}

enum RecommendationReviewResult {
  saved,
  versionChanged,
  reuseRequired,
  unavailable,
  failed,
  obsolete,
}
