/// Defaults to today only when the selected calendar month includes today.
DateTime calendarCreationDate(DateTime selectedMonth, DateTime today) =>
    selectedMonth.year == today.year && selectedMonth.month == today.month
    ? today
    : DateTime(selectedMonth.year, selectedMonth.month);
