import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_event.dart';
import 'support/model_event_search_test_extension.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations_en.dart';
import 'package:life_pilot/l10n/app_localizations_zh.dart';

class _CountedEvent extends EventItem {
  _CountedEvent(
    String id, {
    String text = 'needle',
    List<EventItem> children = const [],
  }) : super(
         id: id,
         name: id,
         description: text,
         subEvents: children,
         startDate: DateTime(2026, 10, 19),
       );

  int reads = 0;
  @override
  String get description {
    reads++;
    return super.description;
  }
}

void main() {
  final loc = AppLocalizationsEn();
  for (final memory in [false, true]) {
    group(memory ? 'memory append' : 'recommended append', () {
      late ModelEvent model;
      void append(List<EventItem> rows) {
        if (memory) {
          model.appendMemoryEvents(rows);
        } else {
          model.appendRecommendedEvents(
            rows,
            isEvent: true,
            now: DateTime(2026, 10, 19),
          );
        }
      }

      setUp(() => model = ModelEvent());

      test('existing search text is reused and new rows become searchable', () {
        final existing = _CountedEvent('existing');
        final added = _CountedEvent('added');
        model
          ..setEvents([existing])
          ..updateSearchKeywords('needle');
        expect(model.getFilteredEvents(loc), [existing]);
        append([added]);
        expect(
          model.getFilteredEvents(loc),
          unorderedEquals([existing, added]),
        );
        expect([existing.reads, added.reads], [1, 1]);
      });

      test('cached child text is retained after another page', () {
        final child = _CountedEvent('child');
        final parent = _CountedEvent(
          'parent',
          text: 'other',
          children: [child],
        );
        model
          ..setEvents([parent])
          ..updateSearchKeywords('needle');
        expect(model.getFilteredEvents(loc), [parent]);
        append([_CountedEvent('new')]);
        expect(model.getFilteredEvents(loc).length, 2);
        expect([parent.reads, child.reads], [1, 1]);
      });

      test('appending does not decode deferred children', () {
        final child = _CountedEvent('child');
        final parent = _CountedEvent('parent', children: [child]);
        model
          ..setEvents([parent])
          ..updateSearchKeywords('needle');
        model.getFilteredEvents(loc);
        append([_CountedEvent('new')]);
        model.getFilteredEvents(loc);
        expect([parent.reads, child.reads], [1, 0]);
      });

      test('duplicate-only and empty pages preserve indexed text', () {
        final existing = _CountedEvent('existing');
        final duplicate = _CountedEvent('existing', text: 'discarded');
        model
          ..setEvents([existing])
          ..updateSearchKeywords('needle');
        if (!memory) {
          model.sortRecommendedContent(
            isEvent: true,
            now: DateTime(2026, 10, 19),
          );
        }
        final filtered = model.getFilteredEvents(loc);
        append([duplicate, duplicate]);
        append([]);
        expect(model.getFilteredEvents(loc), same(filtered));
        expect(filtered, [existing]);
        expect([existing.reads, duplicate.reads], [1, 0]);
      });

      test('same-page duplicate IDs keep the first new row', () {
        final first = _CountedEvent('new');
        final duplicate = _CountedEvent('new', text: 'discarded');
        append([first, duplicate]);
        model.updateSearchKeywords('needle');
        expect(model.getFilteredEvents(loc), [first]);
        expect(model.findEventById('new'), same(first));
        expect(duplicate.reads, 0);
      });

      test('a read-only first page still accepts later pages', () {
        final first = _CountedEvent('first');
        final next = _CountedEvent('next');
        model.setProgressiveEvents(List<EventItem>.unmodifiable([first]));

        append([next]);

        model.updateSearchKeywords('needle');
        expect(model.getFilteredEvents(loc), containsAll([first, next]));
      });

      test('an explicit edit still invalidates appended search text', () {
        final existing = _CountedEvent('existing');
        model
          ..setEvents([existing])
          ..updateSearchKeywords('needle');
        model.getFilteredEvents(loc);
        append([_CountedEvent('new')]);
        model.getFilteredEvents(loc);
        existing.description = 'changed';
        model.updateEvent(existing);
        expect(model.getFilteredEvents(loc).single.id, 'new');
        model.updateSearchKeywords('changed');
        expect(model.getFilteredEvents(loc), [existing]);
        expect(existing.reads, 2);
      });

      test('language changes still rebuild localized search labels', () {
        final existing = _CountedEvent('existing')..isFree = true;
        model
          ..setEvents([existing])
          ..updateSearchKeywords('free');
        expect(model.getFilteredEvents(loc), [existing]);
        append([_CountedEvent('new')..isFree = false]);
        model.getFilteredEvents(loc);
        expect(model.getFilteredEvents(AppLocalizationsZh()), isEmpty);
        model.updateSearchKeywords('免費');
        expect(model.getFilteredEvents(AppLocalizationsZh()), [existing]);
      });

      test('data-scope reset does not reuse old appended rows', () {
        append([_CountedEvent('same')]);
        model.updateSearchKeywords('needle');
        model.getFilteredEvents(loc);
        model.resetForDataScope();
        append([_CountedEvent('same', text: 'private-other')]);
        model.updateSearchKeywords('needle');
        expect(model.getFilteredEvents(loc), isEmpty);
      });
    });
  }
}
