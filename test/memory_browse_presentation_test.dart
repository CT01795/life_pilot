import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/memory_trace/memory_browse_presentation.dart';

void main() {
  test('map selection returns to the list; changing scope resets the map', () {
    final browse = MemoryBrowsePresentation()..bind(('owner', 'device'));
    browse.toggleMap();
    browse.bind(('owner', 'device'));
    expect(browse.showMap, isTrue);
    browse.selectCity('臺北市', (city) {
      expect(city, '臺北市');
      expect(browse.showMap, isFalse);
    });
    browse.toggleMap();
    browse.bind(('owner', 'cloud'));
    expect(browse.showMap, isFalse);
  });
}
