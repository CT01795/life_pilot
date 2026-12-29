import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/controller_recommendation_review.dart';
import 'package:life_pilot/event/model_recommendation_review.dart';
import 'package:life_pilot/event/page_recommendation_review.dart';
import 'package:life_pilot/event/repository_recommendation_review.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

Map<String, dynamic> _row(int id, {String kind = 'event'}) => {
  'id': 'report-$id',
  'item_id': 'item-$id',
  'kind': kind,
  'reason': 'copyright',
  'label': 'Report $id',
  'created_at': '2027-01-01T12:00:00.123456Z',
};

class _Repository implements RepositoryRecommendationReview {
  _Repository({required this.page});

  final Future<RecommendationReportPage> Function(RecommendationReport?) page;
  final versions = <String>[];
  int detailReads = 0;

  @override
  Future<RecommendationReportPage> readPage(RecommendationReport? after) =>
      page(after);

  @override
  Future<RecommendationReportDetail?> readDetail(String id) async {
    detailReads++;
    return RecommendationReportDetail.fromJson({
      'name': 'Original title',
      'description': detailReads == 1 ? 'Original content' : 'Updated content',
      'review_version': 'v$detailReads',
    });
  }

  @override
  Future<RecommendationReviewResult> publish(
    String id,
    String version,
    RecommendationMaterialReview review,
  ) async {
    expect(review.complete, isTrue);
    versions.add(version);
    return version == 'v1'
        ? RecommendationReviewResult.versionChanged
        : RecommendationReviewResult.saved;
  }

  @override
  Future<void> keepUnpublished(String id) async {}

  @override
  Future<void> setSuspension(String author, bool suspended) async {}

  @override
  Future<RecommendationReportDetail?> readSubmission(
    String kind,
    String id,
  ) async => null;

  @override
  Future<void> publishSubmission(
    String kind,
    String id,
    String version,
    RecommendationMaterialReview review,
  ) async {}
}

void main() {
  test(
    'retry keeps the loaded queue and uses the last visible report as cursor',
    () async {
      final cursors = <RecommendationReport?>[];
      final repository = _Repository(
        page: (after) async {
          cursors.add(after);
          if (after == null) {
            return RecommendationReportPage.fromJson(List.generate(51, _row));
          }
          if (cursors.length == 2) throw StateError('temporary error');
          return RecommendationReportPage.fromJson([_row(50, kind: 'place')]);
        },
      );
      final controller = ControllerRecommendationReview(repository, () => true);
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.rows, hasLength(50));
      expect(controller.hasMore, isTrue);

      await controller.load(more: true);
      expect(controller.appendFailed, isTrue);
      expect(controller.rows.last.id, 'report-49');

      await controller.load(more: true);
      expect(cursors[1]!.reportedAt.microsecond, 456);
      expect(cursors[1], same(cursors[2]));
      expect(controller.rows.last.id, 'report-50');
      expect(controller.rows.last.isEvent, isFalse);
      expect(controller.rows, hasLength(51));
      expect(controller.hasMore, isFalse);
      expect(controller.appendFailed, isFalse);
    },
  );

  testWidgets(
    'stale review reloads the detail and requires a second confirmation',
    (tester) async {
      final repository = _Repository(
        page: (_) async => RecommendationReportPage.fromJson([
          _row(1),
          _row(2, kind: 'place'),
        ]),
      );
      final scope = ValueNotifier(true);
      addTearDown(scope.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PageRecommendationReview(
            scope: (changes: scope, isCurrent: () => scope.value),
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.event_outlined), findsOneWidget);
      expect(find.byIcon(Icons.place_outlined), findsOneWidget);
      final loc = AppLocalizations.of(tester.element(find.text('Report 1')))!;
      expect(find.textContaining(loc.recommendEvent), findsOneWidget);
      expect(find.textContaining(loc.recommendPlaces), findsOneWidget);
      final material = MaterialLocalizations.of(
        tester.element(find.text('Report 1')),
      );
      final date = DateTime.parse(_row(1)['created_at'] as String).toLocal();
      expect(
        find.textContaining(material.formatShortDate(date)),
        findsNWidgets(2),
      );

      await tester.tap(find.text('Report 1'));
      await tester.pumpAndSettle();
      expect(find.text('Original content'), findsOneWidget);
      Future<void> attest() async {
        for (final part in RecommendationMaterial.values) {
          final checkbox = find.byKey(ValueKey(part));
          await tester.ensureVisible(checkbox);
          await tester.tap(checkbox);
          await tester.pumpAndSettle();
        }
      }

      final publish = find.widgetWithText(
        FilledButton,
        loc.recommendationRepublish,
      );
      expect(tester.widget<FilledButton>(publish).onPressed, isNull);
      await attest();
      await tester.tap(publish);
      await tester.pumpAndSettle();
      expect(repository.versions, ['v1']);
      expect(repository.detailReads, 2);
      expect(find.text('Updated content'), findsOneWidget);
      expect(find.text(loc.recommendationReviewVersionChanged), findsWidgets);
      expect(tester.widget<FilledButton>(publish).onPressed, isNull);

      await attest();
      await tester.tap(publish);
      await tester.pumpAndSettle();
      expect(repository.versions, ['v1', 'v2']);
      expect(find.text('Report 1'), findsNothing);
      expect(find.text('Report 2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
