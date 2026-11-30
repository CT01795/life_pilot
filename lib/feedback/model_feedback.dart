import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/value_parser.dart';

class ModelFeedback {
  final int id;
  final String subject;
  String content;
  bool contentLoaded;
  final List<String>? cc;
  List<String>? screenshotPaths;
  bool screenshotGalleryOpened = false;
  final String? createdBy;
  final DateTime createdAt;
  bool? isOk;
  String? dealBy;
  DateTime? dealAt;
  String status;

  ModelFeedback({
    required this.id,
    required this.subject,
    required this.content,
    this.contentLoaded = true,
    this.cc,
    this.screenshotPaths,
    this.createdBy,
    required this.createdAt,
    this.isOk,
    this.dealBy,
    this.dealAt,
    this.status = 'pending',
  });

  factory ModelFeedback.fromMap(Map<String, dynamic> map) {
    return ModelFeedback(
      id: parseIntValue(map[Fields.id]),
      subject: parseStringValue(map['subject']),
      content: parseStringValue(map['content']),
      contentLoaded: map['content_loaded'] != false,
      cc: (map['cc'] as List<dynamic>?)?.map(parseStringValue).toList(),
      createdBy: parseStringValue(map[Fields.createdBy]),
      createdAt: tryParseDateTimeValue(map[Fields.createdAt]) ?? DateTime.now(),
      isOk: map['is_ok'] is bool
          ? map['is_ok']
          : parseStringValue(map['is_ok']).toLowerCase() == 'true',
      dealBy: parseStringValue(map['deal_by']),
      dealAt: parseStringValue(map['deal_at']).trim().isNotEmpty
          ? tryParseDateTimeValue(map['deal_at'])
          : null,
      status: parseStringValue(
        map['status'],
        fallback: map['is_ok'] == true ? 'completed' : 'pending',
      ),
    );
  }

  Map<String, dynamic> toMap() => {
    Fields.id: id,
    'is_ok': isOk ?? false,
    'deal_by': dealBy,
    'deal_at': dealAt?.toUtc().toIso8601String(),
    'status': status,
  };

  /// Proposed status for persistence; the displayed record is unchanged.
  ModelFeedback withStatus(String nextStatus, String admin, DateTime now) =>
      ModelFeedback(
        id: id,
        subject: subject,
        content: content,
        contentLoaded: contentLoaded,
        cc: cc,
        screenshotPaths: screenshotPaths,
        createdBy: createdBy,
        createdAt: createdAt,
        status: nextStatus,
        isOk: nextStatus == 'completed',
        dealBy: nextStatus == 'pending' ? null : admin,
        dealAt: nextStatus == 'completed' ? now.toUtc() : null,
      );
}

class FeedbackDetail {
  const FeedbackDetail({required this.content, required this.screenshotPaths});

  final String content;
  final List<String> screenshotPaths;
}
