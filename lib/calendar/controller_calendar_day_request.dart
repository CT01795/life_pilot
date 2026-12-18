/// Only the last day selection may present a route or a read error.
final class ControllerCalendarDayRequest {
  int _revision = 0;

  void invalidate() => _revision++;

  bool Function() begin(bool Function() isInScope) {
    final revision = ++_revision;
    return () => revision == _revision && isInScope();
  }
}
