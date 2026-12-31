enum EventDateShortcut {
  today,
  weekend;

  (DateTime, DateTime) dates(DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    if (this == today) return (day, day);
    final saturday = day.weekday == DateTime.sunday
        ? -1
        : DateTime.saturday - day.weekday;
    return (
      DateTime(day.year, day.month, day.day + saturday),
      DateTime(day.year, day.month, day.day + saturday + 1),
    );
  }
}

class SearchFilter {
  String keywords;
  List<String> tags = [];
  DateTime? startDate;
  DateTime? endDate;

  SearchFilter({this.keywords = '', this.startDate, this.endDate});

  void clear() {
    keywords = '';
    tags = [];
    startDate = null;
    endDate = null;
  }
}
