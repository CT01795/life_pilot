import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/memory_trace/widgets_memory_scroll_scope.dart';

void main() {
  testWidgets(
    'refresh keeps offset; changing filters or returning to an old city resets it',
    (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      Future<void> show(
        String city, {
        bool showMap = false,
        int revision = 0,
      }) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WidgetsMemoryScrollScope(
              filter: city,
              child: showMap
                  ? const Text('Map')
                  : ListView.builder(
                      key: const PageStorageKey('timeline'),
                      controller: scroll,
                      itemExtent: 60,
                      itemCount: 100,
                      itemBuilder: (_, index) => Text('$revision: $index'),
                    ),
            ),
          ),
        ),
      );

      await show('Taipei');
      scroll.jumpTo(720);
      await tester.pump();
      await show('Taipei', revision: 1);
      expect(scroll.offset, 720);
      await show('Taipei', showMap: true);
      await show('Taipei', revision: 2);
      expect(scroll.offset, 720);
      await show('Tainan');
      expect(scroll.offset, 0);
      scroll.jumpTo(360);
      await tester.pump();
      await show('Taipei');
      expect(scroll.offset, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
