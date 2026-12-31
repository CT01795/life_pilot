import 'package:life_pilot/event/model_event_item.dart';

enum RecommendationQuickFilter { free, indoor, outdoor }

enum RecommendationAgeBand {
  any(null, null),
  toddler(0, 3),
  preschool(4, 6),
  schoolAge(7, 12),
  teen(13, 17);

  const RecommendationAgeBand(this.min, this.max);
  final int? min, max;

  bool matches(EventItem event) {
    if (this == any) return true;
    final lower = event.ageMin;
    final upper = event.ageMax;
    return (lower == null || lower <= max!) && (upper == null || upper >= min!);
  }
}

typedef RecommendationQuickFilters = ({
  bool freeOnly,
  bool? outdoor,
  RecommendationAgeBand age,
});

typedef RecommendationUnmarkedFields = ({bool price, bool venue, bool age});
const noRecommendationUnmarkedFields = (price: false, venue: false, age: false);

const noRecommendationQuickFilters = (
  freeOnly: false,
  outdoor: null,
  age: RecommendationAgeBand.any,
);

extension RecommendationQuickFilterRules on RecommendationQuickFilters {
  bool get isActive =>
      freeOnly || outdoor != null || age != RecommendationAgeBand.any;

  RecommendationQuickFilters withAge(RecommendationAgeBand value) =>
      (freeOnly: freeOnly, outdoor: outdoor, age: value);

  bool includes(RecommendationQuickFilter filter) => switch (filter) {
    RecommendationQuickFilter.free => freeOnly,
    RecommendationQuickFilter.indoor => outdoor == false,
    RecommendationQuickFilter.outdoor => outdoor == true,
  };

  RecommendationQuickFilters toggle(RecommendationQuickFilter filter) =>
      switch (filter) {
        RecommendationQuickFilter.free => (
          freeOnly: !freeOnly,
          outdoor: outdoor,
          age: age,
        ),
        RecommendationQuickFilter.indoor => (
          freeOnly: freeOnly,
          outdoor: outdoor == false ? null : false,
          age: age,
        ),
        RecommendationQuickFilter.outdoor => (
          freeOnly: freeOnly,
          outdoor: outdoor == true ? null : true,
          age: age,
        ),
      };

  /// Exclude known mismatches, not listings whose details are incomplete.
  bool matches(EventItem event) =>
      (!freeOnly || event.isFree != false) &&
      (outdoor == null ||
          event.isOutdoor == null ||
          event.isOutdoor == outdoor) &&
      age.matches(event);

  RecommendationUnmarkedFields unmarkedFields(EventItem event) => (
    price: freeOnly && event.isFree == null,
    venue: outdoor != null && event.isOutdoor == null,
    age:
        age != RecommendationAgeBand.any &&
        event.ageMin == null &&
        event.ageMax == null,
  );
}
