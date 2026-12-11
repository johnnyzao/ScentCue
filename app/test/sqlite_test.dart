import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:scent_cue/src/collection_entry.dart';
import 'package:scent_cue/src/collection_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'SQLite reads v1 once, isolates accounts and rolls back a failed sync',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      var reads = 0;
      final storage = LocalCollection(
        databasePath: inMemoryDatabasePath,
        legacyReader: () async {
          reads++;
          return jsonEncode(exampleEntries);
        },
      );
      addTearDown(storage.close);
      expect((await storage.load()).length, 3);
      await storage.save([]);
      expect(await storage.load(), isEmpty);
      expect(reads, 1);
      const sample = CollectionEntry(
        id: 'one',
        destination: Destination.collection,
        manualName: 'Teste',
        volume: 1.75,
        priceCents: 125,
      );
      await storage.save([sample]);
      final db = await databaseFactory.openDatabase(inMemoryDatabasePath);
      await db.execute(
        "CREATE TRIGGER stop_sync BEFORE INSERT ON docs WHEN NEW.id='base.profileA' BEGIN SELECT RAISE(ABORT,'interrupted'); END",
      );
      await expectLater(
        storage.acceptSync('profileA', backup([sample])),
        throwsA(isA<DatabaseException>()),
      );
      expect(await storage.read('profileA'), isNull);
      expect((await storage.load()).single.priceCents, 125);
      await db.execute('DROP TRIGGER stop_sync');
      await storage.acceptSync('profileA', backup([sample]));
      expect(restore((await storage.read('guest'))!), isEmpty);
      expect((await storage.load()).single.priceCents, 125);
      storage.profile = 'profileB';
      expect(await storage.load(), isEmpty);
      storage.profile = 'profileA';
      await storage.save([
        sample.change({'note': 'offline'}),
      ]);
      expect(
        restore((await storage.read('base.profileA'))!).single.note,
        isEmpty,
      );
      await expectLater(
        Future.sync(() => storage.save([sample, sample])),
        throwsFormatException,
      );
      expect((await storage.load()).single.note, 'offline');
      await storage.clear('profileA');
      expect(await storage.load(), isEmpty);
    },
  );
}
