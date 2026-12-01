import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';
import 'package:life_pilot/feedback/model_feedback.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/repository_session_reads.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/feedback/model_feedback_page.dart';
import 'package:life_pilot/feedback/model_feedback_thumbnail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class _ScreenshotDownloadQueue {
  final _pending = Queue<Completer<void>>();
  int _active = 0;
  Future<T> run<T>(Future<T> Function() action) async {
    if (_active >= 3) {
      final next = Completer<void>();
      _pending.add(next);
      await next.future;
    } else {
      _active++;
    }
    try {
      return await action();
    } finally {
      if (_pending.isEmpty) {
        _active--;
      } else {
        _pending.removeFirst().complete();
      }
    }
  }
}

class ServiceFeedback {
  Future<FeedbackPage> loadFeedbackPage({
    required Set<String> statuses,
    FeedbackCursor? before,
    bool fresh = false,
  }) {
    const allowed = {'pending', 'in_progress', 'completed'};
    if (statuses.any((s) => !allowed.contains(s))) {
      return Future.error(ArgumentError('Invalid feedback status'));
    }
    if (statuses.isEmpty) {
      return Future.value(const FeedbackPage(rows: [], hasMore: false));
    }
    final selected = statuses.toList()..sort();
    final client = supabase;
    return RepositorySessionReads(client).read(
      'feedback',
      (
        'page',
        selected.join(','),
        before?.createdAt?.toUtc().toIso8601String(),
        before?.id,
      ),
      () async {
        final result = await client.rpc(
          'get_feedback_summary_page',
          params: {
            'p_statuses': selected,
            'p_before_created_at': before?.createdAt?.toUtc().toIso8601String(),
            'p_before_id': before?.id,
            'p_limit': FeedbackPage.size + 1,
          },
        );
        if (result is! List) {
          throw const FormatException('Invalid feedback summary page');
        }
        return FeedbackPage.fromRows(
          result.map((row) => Map<String, dynamic>.from(row as Map)).toList(),
        );
      },
      fresh: fresh,
    );
  }

  Future<FeedbackDetail> loadDetail(int id) async {
    final client = supabase;
    final owner = client.auth.currentUser?.id;
    if (owner == null) throw StateError('Authentication required');
    return RepositorySessionReads(client).read('feedback-detail', id, () async {
      final row = await client
          .from(TableNames.feedback)
          .select('content,screenshot_paths')
          .eq(Fields.id, id)
          .maybeSingle();
      if (client.auth.currentUser?.id != owner) {
        throw StateError('Feedback account changed');
      }
      if (row == null) throw StateError('Feedback no longer visible');
      return FeedbackDetail(
        content: parseStringValue(row['content']),
        screenshotPaths: List.unmodifiable(
          (row['screenshot_paths'] as List? ?? const [])
              .map(parseStringValue)
              .where((path) => path.isNotEmpty),
        ),
      );
    });
  }

  Future<void> sendFeedback({
    required String account,
    required String subject,
    required String content,
    List<String>? cc, // ← 改成 List<String>
    List<Uint8List>? screenshots, // ← 支援多張
  }) async {
    final client = supabase;
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw StateError('Authentication required');
    final paths = <String>[];
    final uploaded = <String>[];
    final reads = RepositorySessionReads(client);
    reads.invalidate('feedback');
    try {
      for (final bytes in screenshots ?? const <Uint8List>[]) {
        Uint8List? thumbnail;
        try {
          thumbnail = await ModelFeedbackThumbnail.encode(bytes);
        } catch (_) {
          // An un-decodable preview must not make the original unavailable.
        }
        final suffix = thumbnail == null
            ? '.png'
            : ModelFeedbackThumbnail.originalSuffix;
        final path = '$userId/${const Uuid().v4()}$suffix';
        if (client.auth.currentUser?.id != userId) {
          throw StateError('Feedback account changed');
        }
        await client.storage
            .from('feedback-screenshots')
            .uploadBinary(
              path,
              bytes,
              fileOptions: const FileOptions(contentType: 'image/png'),
            );
        uploaded.add(path);
        if (thumbnail != null) {
          if (client.auth.currentUser?.id != userId) {
            throw StateError('Feedback account changed');
          }
          final previewPath = ModelFeedbackThumbnail.pathFor(path)!;
          await client.storage
              .from('feedback-screenshots')
              .uploadBinary(
                previewPath,
                thumbnail,
                fileOptions: const FileOptions(contentType: 'image/png'),
              );
          uploaded.add(previewPath);
        }
        paths.add(path);
      }
      if (client.auth.currentUser?.id != userId) {
        throw StateError('Feedback account changed');
      }
      await client.from(TableNames.feedback).insert({
        'subject': subject,
        'content': content,
        'cc': cc, // text[]
        'screenshot_paths': paths,
        Fields.createdBy: account,
        Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
        'is_ok': false,
      });
    } catch (_) {
      if (uploaded.isNotEmpty) {
        try {
          await client.storage.from('feedback-screenshots').remove(uploaded);
        } catch (_) {}
      }
      rethrow;
    } finally {
      reads.invalidate('feedback');
    }
  }

  static final _downloadQueues = Expando<_ScreenshotDownloadQueue>();
  Future<Uint8List> downloadScreenshot(String path) {
    final client = supabase;
    final scope = client.auth.currentSession?.accessToken;
    final queue = _downloadQueues[client] ??= _ScreenshotDownloadQueue();
    return RepositorySessionReads(client).read(
      'feedback-screenshot-bytes',
      path,
      () => queue.run(() {
        if (scope == null || client.auth.currentSession?.accessToken != scope) {
          throw StateError('Feedback account changed');
        }
        return client.storage.from('feedback-screenshots').download(path);
      }),
    );
  }

  Future<void> updateFeedback({required ModelFeedback feedback}) async {
    final data = feedback.toMap();
    final client = supabase;
    final reads = RepositorySessionReads(client);
    reads.invalidate('feedback');
    try {
      await client
          .from(TableNames.feedback)
          .update({
            'is_ok': data['is_ok'],
            'deal_by': data['deal_by'],
            'deal_at': data['deal_at'],
            'status': data['status'],
          })
          .eq(Fields.id, data[Fields.id]);
    } finally {
      reads.invalidate('feedback');
    }
  }
}
