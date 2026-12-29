import 'package:life_pilot/event/model_recommendation_review.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RepositoryRecommendationReview {
  const RepositoryRecommendationReview(this._client);

  final SupabaseClient _client;

  Future<RecommendationReportPage> readPage(RecommendationReport? after) async {
    final rows = await _client.rpc(
      'admin_list_recommendation_reports_page',
      params: {
        'p_after_at': after?.reportedAt.toUtc().toIso8601String(),
        'p_after_id': after?.id,
      },
    );
    return RecommendationReportPage.fromJson(rows as List);
  }

  Future<RecommendationReportDetail?> readDetail(String id) async {
    final row = await _client.rpc(
      'admin_recommendation_report_detail',
      params: {'p_id': id},
    );
    return row == null
        ? null
        : RecommendationReportDetail.fromJson(row as Map<String, dynamic>);
  }

  Future<RecommendationReviewResult> publish(
    String id,
    String version,
    RecommendationMaterialReview review,
  ) async {
    try {
      await _client.rpc(
        'admin_republish_material_review',
        params: {
          'p_id': id,
          'p_review_version': version,
          'p_checks': review.wireChecks,
        },
      );
      return RecommendationReviewResult.saved;
    } on PostgrestException catch (error) {
      return switch (error.message) {
        'recommendation_review_version_changed' =>
          RecommendationReviewResult.versionChanged,
        'recommendation_reuse_approval_required' =>
          RecommendationReviewResult.reuseRequired,
        'recommendation_report_unavailable' =>
          RecommendationReviewResult.unavailable,
        _ => RecommendationReviewResult.failed,
      };
    }
  }

  Future<RecommendationReportDetail?> readSubmission(
    String kind,
    String id,
  ) async {
    final row = await _client.rpc(
      'admin_recommendation_material_detail',
      params: {'p_kind': kind, 'p_item_id': id},
    );
    return row == null
        ? null
        : RecommendationReportDetail.fromJson(row as Map<String, dynamic>);
  }

  Future<void> publishSubmission(
    String kind,
    String id,
    String version,
    RecommendationMaterialReview review,
  ) async {
    await _client.rpc(
      'admin_publish_material_review',
      params: {
        'p_kind': kind,
        'p_item_id': id,
        'p_review_version': version,
        'p_checks': review.wireChecks,
      },
    );
  }

  Future<void> keepUnpublished(String id) async {
    await _client.rpc(
      'admin_resolve_recommendation_report',
      params: {'p_id': id, 'p_unpublish': true},
    );
  }

  Future<void> setSuspension(String author, bool suspended) async {
    await _client.rpc(
      'admin_set_recommendation_posting_suspension',
      params: {'p_author': author, 'p_suspended': suspended},
    );
  }
}
