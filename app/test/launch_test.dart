import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scent_cue/main.dart';
import 'package:scent_cue/src/locale.dart';
import 'package:scent_cue/src/collection_entry.dart';
import 'package:scent_cue/src/collection_store.dart';
import 'package:scent_cue/src/note_names.dart';
import 'package:scent_cue/src/offline_catalogue.dart';
import 'package:scent_cue/src/wardrobe.dart';

const bottle = CollectionEntry(
  id: 'local-23',
  destination: Destination.collection,
  manualName: 'Mar',
  volume: 1.75,
  kind: 'sample',
  priceCents: 255,
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('empty, interrupted and repeated v1 migration', () async {
    String? saved;
    var writes = 0;
    final old = jsonEncode([
      {
        'id': 'local-23',
        'destination': 'wishlist',
        'name': 'Mar',
        'house': 'Casa',
        'priceCents': 2500,
        'catalogId': 'old',
        'volume': 75,
        'example': false,
      },
      exampleEntries.first,
    ]);
    Future<List<CollectionEntry>> run() => migrate(
      current: () async => saved,
      legacy: () async => old,
      commit: (s) async {
        if (writes++ == 0) throw StateError('interrupted');
        saved = s;
      },
    );
    await expectLater(run(), throwsStateError);
    expect(saved, isNull);
    final entries = await run();
    expect(entries.last.example, isTrue);
    expect(entries.first.priceCents, 2500);
    expect(entries.first.volume, 75);
    expect(entries.first.destination, Destination.wishlist);
    expect(entries.first.name, 'Mar');
    expect((await run()).first.id, 'local-23');
    expect(writes, 2);
    expect(
      await migrate(
        current: () async => null,
        legacy: () async => null,
        commit: (_) async {},
      ),
      isEmpty,
    );
  });
  test('corrupt sources must not be overwritten', () async {
    for (final bad in ['bad', '[{}]', '[null]']) {
      await expectLater(
        migrate(
          current: () async => null,
          legacy: () async => bad,
          commit: (_) async => fail('commit'),
        ),
        throwsA(anything),
      );
    }
    expect(() => restore('{"schema":999,"entries":[]}'), throwsFormatException);
    expect(() => restore(backup([bottle, bottle])), throwsFormatException);
    expect(
      () => restore(
        backup([
          bottle.change({'remaining': 5}),
        ]),
      ),
      throwsFormatException,
    );
  });
  test('private backup, decimal samples and CSV safety', () {
    expect(ml('1,750'), 1.75);
    expect(ml('1.0001'), isNull);
    expect(cents('1,05'), 105);
    expect(cents('1e3'), isNull);
    expect(cents('1.2'), 120);
    final e = bottle.change({
      'note': '=X',
      'wears': {'a': '2026-01-01', 'b': '2026-01-02'},
      'tiers': {'x': 'A'},
    });
    final saved = backup([e, ...exampleEntries]);
    expect(restore(saved).single.toJson(), e.toJson());
    expect(spreadsheet([e]), contains("'=X"));
    expect(e.costPerWear, 1.275);
    expect(bottle.costPerWear, isNull);
    expect(e.change({'priceCents': null}).costPerWear, isNull);
  });
  test(
    'repeat restore keeps edits live and creates a single archived copy',
    () {
      final revised = bottle.change({'note': 'newer local note'});
      final first = mergeBackup([revised], [bottle]);
      expect(first.conflicts, 1);
      expect(first.entries.first.note, revised.note);
      expect(first.entries.last.archived, isTrue);
      final second = mergeBackup(first.entries, [bottle]);
      expect(second.conflicts, 0);
      expect(backup(second.entries), backup(first.entries));
    },
  );
  testWidgets('empty shelf at 320px with large text and reduced motion', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 680);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ScentCueApp(
        store: (load: () async => [], save: (_) async {}),
        catalogue: OfflineCatalogue.basic,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Adicionar o primeiro perfume'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('two-device edits merge. Deletions win over unchanged offline data', () {
    final a = bottle.change({
      'note': 'a',
      'wears': {'w': '2025-01-01'},
    });
    final b = bottle.change({
      'shop': 'b',
      'wears': {'k': '2025-01-02'},
    });
    final merged = reconcile([bottle], [a], [b]);
    expect(merged.conflicts, 0);
    expect(merged.entries.single.wears.length, 2);
    expect(merged.entries.single.shop, 'b');
    expect(merged.entries.single.note, 'a');
    expect(reconcile([bottle], [bottle], []).entries, isEmpty);
    expect(reconcile([bottle], [], [a]).entries.single.archived, isTrue);
    final both = reconcile([bottle], [a], [
      bottle.change({'note': 'c'}),
    ]);
    expect(both.entries.where((e) => e.archived).length, 1);
    expect(both.conflicts, 1);
    expect(reconcile([], [bottle], [bottle]).entries.length, 1);
  });
  test('suggestions exclude empty, archived, examples and wishlist', () {
    final day = DateTime(2026, 1, 1);
    final list = [
      ...exampleEntries,
      bottle,
      bottle.change({'archived': true}),
      bottle.change({'remaining': 0}),
      bottle.change({'destination': 'wishlist'}),
    ];
    expect(rotation(list, day), [bottle]);
    expect(rotation([], day), isEmpty);
  });
  test('PT + EN note search and missing notes', () async {
    final timer = Stopwatch()..start();
    final catalog = await OfflineCatalogue.load();
    final elapsed = timer.elapsedMilliseconds;
    timer.reset();
    for (final q in [
      'bergamot',
      'baunilha',
      'vanilla',
      'aventus',
      'amouage',
      'vetiver',
      'hermes',
      'tonka bean',
      'EDP',
      'amber',
    ]) {
      expect(catalog.search(q), isNotEmpty);
    }
    final ms = timer.elapsedMilliseconds;
    final hits = catalog.search(
      'pineapple',
      include: {'Bergamota'},
      avoid: {'Lavanda'},
    );
    expect(hits.any((f) => f.id == 'aventus'), isTrue);
    expect(
      hits.every((f) => f.notes.isNotEmpty && !f.notes.contains('Lavanda')),
      isTrue,
    );
    expect(englishNotes.length, 417);
    expect(OfflineCatalogue.basic.search('encre', avoid: {'Rosa'}), isEmpty);
    final large = List.generate(2000, (i) => bottle.change({'id': 'test-$i'}));
    timer.reset();
    expect(rotation(large, DateTime(2026)).length, 2000);
    debugPrint(
      'catalogue ${catalog.perfumes.length}: ${elapsed}ms, 10 searches: ${ms}ms, 2k rotation: ${timer.elapsedMilliseconds}ms',
    );
  });
  for (final lang in ['pt', 'en']) {
    testWidgets('wear, undo, diary, settings in $lang', (tester) async {
      tester.view.physicalSize = Size(lang == 'pt' ? 350 : 430, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final prefs = Preferences()
        ..language = lang
        ..mode = lang == 'en' ? 'day' : 'night';
      var data = [bottle];
      await tester.pumpWidget(
        ScentCueApp(
          prefs: prefs,
          store: (
            load: () async => data,
            save: (e) async {
              data = e;
            },
          ),
          catalogue: OfflineCatalogue.basic,
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.text(lang == 'en' ? 'Wore today' : 'Usei hoje'));
      expect(data.single.wears.length, 1);
      await tap(find.text(lang == 'en' ? 'Undo' : 'Desfazer'));
      expect(data.single.wears, isEmpty);
      await tap(find.text(lang == 'en' ? 'Wore today' : 'Usei hoje'));
      await tap(find.text(lang == 'en' ? 'Diary' : 'Diário'));
      expect(find.byType(CalendarDatePicker), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tap(find.byTooltip(lang == 'en' ? 'Settings' : 'Definições'));
      await tap(find.text(lang == 'en' ? 'Português' : 'English'));
      expect(
        find.text(lang == 'en' ? 'Definições' : 'Settings'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
