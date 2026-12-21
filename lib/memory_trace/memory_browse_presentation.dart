/// View-only state shared by the two memory toolbars and results panels.
/// City and filter data still belong to the caller's Controller.
final class MemoryBrowsePresentation {
  Object? _scope;
  bool _showMap = false;
  bool get showMap => _showMap;

  void bind(Object scope) {
    if (_scope == scope) return;
    _scope = scope;
    reset();
  }

  void reset() => _showMap = false;
  void toggleMap() => _showMap = !_showMap;

  void selectCity(String? city, void Function(String?) onSelected) {
    reset();
    onSelected(city);
  }
}
