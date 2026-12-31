import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_recommendation_quick_filters.dart';
import 'package:life_pilot/event/model_search_filter.dart';

void main() {
  test(
    'quick filters retain unmarked entries but exclude known mismatches',
    () {
      final unknown = EventItem(id: 'unknown', name: 'Unknown');
      final freeIndoor = EventItem(
        id: 'studio',
        name: 'Studio',
        isFree: true,
        isOutdoor: false,
      );
      final freeOutdoor = EventItem(
        id: 'park',
        name: 'Park',
        isFree: true,
        isOutdoor: true,
      );
      final paidIndoor = EventItem(
        id: 'museum',
        name: 'Museum',
        isFree: false,
        isOutdoor: false,
      );
      final RecommendationQuickFilters none = noRecommendationQuickFilters;
      final free = none.toggle(RecommendationQuickFilter.free);
      expect(none.matches(unknown), isTrue);
      expect(free.matches(unknown), isTrue);
      expect(free.matches(paidIndoor), isFalse);
      final indoor = free.toggle(RecommendationQuickFilter.indoor);
      expect(indoor.matches(unknown), isTrue);
      expect(none.unmarkedFields(unknown), noRecommendationUnmarkedFields);
      expect(free.unmarkedFields(unknown), (
        price: true,
        venue: false,
        age: false,
      ));
      expect(indoor.unmarkedFields(unknown), (
        price: true,
        venue: true,
        age: false,
      ));
      expect(indoor.unmarkedFields(freeIndoor), noRecommendationUnmarkedFields);
      expect(indoor.matches(freeIndoor), isTrue);
      expect(indoor.matches(freeOutdoor), isFalse);
      expect(indoor.matches(paidIndoor), isFalse);
      final outdoor = indoor.toggle(RecommendationQuickFilter.outdoor);
      expect(outdoor.includes(RecommendationQuickFilter.indoor), isFalse);
      expect(outdoor.matches(freeOutdoor), isTrue);
      expect(outdoor.matches(unknown), isTrue);
      expect(outdoor.matches(freeIndoor), isFalse);
      expect(outdoor.toggle(RecommendationQuickFilter.outdoor), free);
    },
  );
  test('age bands keep unmarked items and rule out known mismatches', () {
    final RecommendationQuickFilters none = noRecommendationQuickFilters;
    final age = none.withAge(RecommendationAgeBand.preschool);
    final unknown = EventItem(id: 'missing', name: 'Missing');
    expect(age.isActive, isTrue);
    expect(age.matches(unknown), isTrue);
    expect(age.unmarkedFields(unknown).age, isTrue);
    expect(none.unmarkedFields(unknown).age, isFalse);
    expect(
      age.matches(EventItem(id: 'match', name: 'Match', ageMin: 6, ageMax: 9)),
      isTrue,
    );
    expect(
      age.matches(EventItem(id: 'tooOld', name: 'Older only', ageMin: 7)),
      isFalse,
    );
    expect(
      age.matches(EventItem(id: 'tooYoung', name: 'Younger only', ageMax: 3)),
      isFalse,
    );
    expect(
      age.toggle(RecommendationQuickFilter.free).age,
      RecommendationAgeBand.preschool,
    );
    expect(age.withAge(RecommendationAgeBand.any), none);
  });
  test('weekend shortcut uses Saturday and Sunday across year boundaries', () {
    const weekend = EventDateShortcut.weekend;
    expect(weekend.dates(DateTime(2022, 12, 30, 12)), (
      DateTime(2022, 12, 31),
      DateTime(2023, 1, 1),
    ));
    expect(weekend.dates(DateTime(2023, 1, 1, 18)), (
      DateTime(2022, 12, 31),
      DateTime(2023, 1, 1),
    ));
    expect(EventDateShortcut.today.dates(DateTime(2023, 1, 1, 18)), (
      DateTime(2023, 1, 1),
      DateTime(2023, 1, 1),
    ));
  });

  test(
    'basic details and original link do not count as retained materials',
    () {
      final draft = EventItem(
        id: 'test',
        name: 'An activity',
        source: 'source',
        masterUrl: 'https://example.test/original',
      );
      expect(draft.isFactsOnlyRecommendation, isTrue);
      draft.description = 'Some copy';
      expect(draft.isFactsOnlyRecommendation, isFalse);
      draft.description = ' ';
      draft.masterGraphUrl = 'https://example.test/cover';
      expect(draft.isFactsOnlyRecommendation, isFalse);
      draft.masterGraphUrl = null;
      draft.subEvents = [EventItem(id: 'child', name: 'A session')];
      expect(draft.isFactsOnlyRecommendation, isFalse);
    },
  );
}
