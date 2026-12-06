import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scent_cue/component_gallery.dart';
import 'package:scent_cue/main.dart';
import 'package:scent_cue/src/collection_entry.dart';
import 'package:scent_cue/src/components/component_theme.dart';
import 'package:scent_cue/src/offline_catalogue.dart';
import 'package:scent_cue/src/scent_marks.dart';
import 'package:scent_cue/src/scent_notes.dart';
import 'package:scent_cue/src/shelf_stage.dart';
import 'package:scent_cue/src/steel_theme.dart';

final paper = find.byKey(const ValueKey('collection-mouillette'));

Future<void> openApp(
  WidgetTester tester,
  Future<List<CollectionEntry>> Function() load,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ScentCueApp(
      store: (load: load, save: (_) async {}),
      catalogue: OfflineCatalogue.basic,
    ),
  );
}

void main() {
  testWidgets('Scent Cue usa Newsreader nos títulos e Manrope no corpo', (
    tester,
  ) async {
    await openApp(tester, () async => exampleEntries);
    await tester.pump();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    final masthead = tester.widget<Text>(find.text('Scent Cue'));
    expect(app.title, 'Scent Cue');
    expect(masthead.style?.fontFamily, 'Newsreader');
    expect(
      masthead.style?.fontVariations,
      contains(const FontVariation('wght', 500)),
    );
    expect(app.theme?.textTheme.bodyMedium?.fontFamily, 'Manrope');
    expect(find.text('Valor registado'), findsNothing);
    expect(paper, findsNothing);
  });

  testWidgets('a leitura lenta mostra o papel sem atrasar a prateleira', (
    tester,
  ) async {
    final disk = Completer<List<CollectionEntry>>();
    await openApp(tester, () => disk.future);
    await tester.pump(ScentCueTokens.wait - const Duration(milliseconds: 1));
    expect(paper, findsNothing);
    expect(find.text('A abrir a coleção…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1));
    expect(paper, findsOneWidget);
    final stage = tester.getRect(paper);
    await tester.pump(const Duration(milliseconds: 190));

    disk.complete(exampleEntries);
    await tester.pump();
    expect(paper, findsNothing);
    expect(find.text('A abrir a coleção…'), findsNothing);
    expect(find.text('Terre d’Hermès'), findsOneWidget);
    expect(tester.getTopLeft(find.byType(ShelfStage).first), stage.topLeft);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a prova em papel assenta antes de uma leitura longa terminar', (
    tester,
  ) async {
    final disk = Completer<List<CollectionEntry>>();
    await openApp(tester, () => disk.future);
    await tester.pump(ScentCueTokens.wait);
    await tester.pump();
    expect(paper, findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(paper, findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);

    disk.complete([]);
    await tester.pump();
    await tester.pump();
    expect(paper, findsNothing);
    expect(find.text('Ainda não tens perfumes na coleção.'), findsOneWidget);
  });

  testWidgets('a falha termina a espera e permite repetir a leitura', (
    tester,
  ) async {
    var calls = 0;
    final first = Completer<List<CollectionEntry>>();
    await openApp(
      tester,
      () async => calls++ == 0 ? await first.future : exampleEntries,
    );
    await tester.pump(ScentCueTokens.wait);
    expect(paper, findsOneWidget);
    first.completeError(StateError('Indisponível'));
    await tester.pump();
    expect(paper, findsNothing);
    expect(find.text('Tentar novamente'), findsOneWidget);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pump();
    expect(find.text('Terre d’Hermès'), findsOneWidget);
    expect(calls, 2);
  });

  test('tokens da identidade em Dia e Noite e mapeamento de segmentos e acordes', () {
    expect(SteelPalette.day.segmentNicho, const Color(0xff873a82));
    expect(SteelPalette.night.segmentNicho, const Color(0xffe995e2));
    expect(SteelPalette.day.segmentDesigner, const Color(0xff2c6e8f));
    expect(SteelPalette.night.segmentDesigner, const Color(0xff7cc3e0));
    expect(SteelPalette.day.segmentArabe, const Color(0xffa8561f));
    expect(SteelPalette.night.segmentArabe, const Color(0xffe8a36b));

    for (final palette in const [SteelPalette.day, SteelPalette.night]) {
      expect(palette.tierS, palette.ink);
      expect(palette.tierS, isNot(palette.accent));
      expect(palette.onTierS, palette.canvas);
    }

    expect(ScentSegment.fromLabel('Nicho'), ScentSegment.nicho);
    expect(ScentSegment.fromLabel('Designer'), ScentSegment.designer);
    expect(ScentSegment.fromLabel('Árabe'), ScentSegment.arabe);
    expect(ScentSegment.fromLabel(arabianPerfumery), ScentSegment.arabe);
    expect(ScentSegment.fromLabel('Casa histórica'), isNull);
    expect(ScentSegment.fromLabel('Artesanal'), isNull);
    expect(ScentSegment.fromLabel(''), isNull);

    expect(ScentFamily.resolve('Frutado'), ScentFamily.floral);
    expect(ScentFamily.resolve('Almiscarado'), ScentFamily.ambar);
    expect(ScentFamily.resolve('Mineral'), ScentFamily.aquatico);
    expect(ScentFamily.resolve('Terroso'), ScentFamily.chipre);
  });

  testWidgets('segmentos, notas olfativas e tiers seguem as marcas da identidade', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SteelPalette.night.toTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScentSegmentTag('Nicho'),
                ScentSegmentTag('Designer'),
                ScentSegmentTag(arabianPerfumery, segment: ScentSegment.arabe),
                ScentSegmentTag('Casa histórica'),
                ScentSegmentTag('Artesanal'),
                ScentTierBadge(ScentTier.s),
                ScentTierBadge(ScentTier.d),
                ScentNotes(
                  notes: ['Abacaxi', 'Almíscar', 'Sílex', 'Patchouli'],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ScentSegmentShape), findsNWidgets(3));
    expect(find.text('Casa histórica'), findsOneWidget);
    expect(find.text('Artesanal'), findsOneWidget);

    expect(find.bySemanticsLabel('Tier S, assinatura'), findsOneWidget);
    expect(find.bySemanticsLabel('Tier D, não é para mim'), findsOneWidget);

    expect(find.text('FRUTADO'), findsOneWidget);
    expect(find.text('ALMISCARADO'), findsOneWidget);
    expect(find.text('MINERAL'), findsOneWidget);
    expect(find.text('TERROSO'), findsOneWidget);
    final glyphs = tester
        .widgetList<ScentFamilyGlyph>(find.byType(ScentFamilyGlyph))
        .map((widget) => widget.family)
        .toList();
    expect(
      glyphs,
      containsAllInOrder([
        ScentFamily.floral,
        ScentFamily.ambar,
        ScentFamily.aquatico,
        ScentFamily.chipre,
      ]),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a galeria apresenta segmentos, famílias e tiers sem erros', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ComponentGallery());
    await tester.pumpAndSettle();

    expect(find.text('Segmentos, famílias e tiers'), findsOneWidget);
    expect(find.byType(ScentFamilyChip), findsNWidgets(8));
    expect(find.byType(ScentTierBadge), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });
}
