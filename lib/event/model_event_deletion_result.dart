/// The data write has committed. Any remaining action only touches reminders.
final class EventDeletionResult {
  const EventDeletionResult({this.retryReminder});

  final Future<bool> Function()? retryReminder;
}
