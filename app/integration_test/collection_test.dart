import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scent_cue/main.dart';
import 'package:scent_cue/src/collection_store.dart';
import 'package:scent_cue/src/offline_catalogue.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('save a sample, record a wear and reopen SQLite', (tester) async {
    final path = 'integration-${DateTime.now().microsecondsSinceEpoch}.db';
    final disk = LocalCollection(
      databasePath: path,
      legacyReader: () async => null,
    );
    addTearDown(() async {
      await disk.close();
      await deleteDatabase(path);
    });
    await tester.pumpWidget(
      ScentCueApp(store: disk.store, catalogue: OfflineCatalogue.basic),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String text) async {
      final f = find.text(text);
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap('Adicionar o primeiro perfume');
    await tap('Entrada manual');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nome do perfume'),
      'Mar',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Volume (ml)'),
      '1,75',
    );
    await tap('Amostra');
    await tap('Guardar em Coleção');
    await tap('Usei hoje');
    await tester.pumpWidget(const SizedBox.shrink());
    final rows = await disk.load();
    expect(rows.single.volume, 1.75);
    expect(rows.single.kind, 'sample');
    expect(rows.single.wears.length, 1);
  });
}
