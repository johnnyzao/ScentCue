import 'package:scent_cue/src/shelf_stage.dart';
import 'package:scent_cue/src/locale.dart';
import 'package:scent_cue/src/editorial_gallery.dart';

import 'dart:async';

import 'package:scent_cue/main.dart';
import 'package:flutter/services.dart';
import 'package:scent_cue/src/bottle_detail.dart';
import 'package:scent_cue/src/bottle_photo.dart';
import 'package:scent_cue/src/bottle_showcase.dart';
import 'package:scent_cue/src/bottle_viewer.dart';
import 'package:scent_cue/src/catalog_search.dart';
import 'package:scent_cue/src/fragrance.dart';
import 'package:scent_cue/src/collection_entry.dart';
import 'package:scent_cue/src/collection_store.dart';
import 'package:scent_cue/src/components/surfaces.dart';
import 'package:scent_cue/src/motion_cues.dart';
import 'package:scent_cue/src/navigation_motion.dart';
import 'package:scent_cue/src/offline_catalogue.dart';
import 'package:scent_cue/src/steel_theme.dart';
import 'package:scent_cue/src/scent_notes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Disk {
  List<Map<String, Object?>> data = exampleEntries
      .map((e) => e.toJson())
      .toList();
  bool fail = false;
  Completer<void>? gate;

  CollectionStore get store => (
    load: () async => data.map(CollectionEntry.fromJson).toList(),
    save: (entries) async {
      if (gate != null) await gate!.future;
      if (fail) throw StateError('Storage unavailable');
      data = entries.map((e) => e.toJson()).toList();
    },
  );
}

void _phone(WidgetTester tester, [Size size = const Size(390, 844)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder _nav(String name) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(name));

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _enter(WidgetTester tester, String label, String value) async {
  final finder = _field(label);
  await tester.ensureVisible(finder);
  await tester.enterText(finder, value);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late OfflineCatalogue full;
  setUpAll(() async => full = await OfflineCatalogue.load());

  test('menu layers follow one reversible clock even when retargeted', () {
    final motion = ScentCueTabMotion(const TestVSync());
    addTearDown(motion.dispose);
    motion.select(1);
    expect(motion.clock.duration?.inMilliseconds, 570);
    expect(motion.panelOffset, const Offset(27, 9));
    expect(motion.panelOpacity, .70);
    final start = motion.pose(0);
    motion.clock.value = .3;
    final previous = motion.pose(0), incoming = motion.pose(1);
    expect(previous.dx, lessThan(0));
    expect(incoming.dx, greaterThan(0));
    expect(incoming.dx - previous.dx, closeTo(1, .001));
    motion.clock.value = .8;
    expect(motion.glow, closeTo(0, .01));
    motion.clock.value = 0;
    expect(motion.pose(0), start);
    motion.clock.value = .3;
    expect(motion.pose(1), incoming);
    motion.select(0);
    expect(motion.pose(0), previous);
    expect(motion.pose(1), incoming);
    motion.clock.value = 1;
    expect(motion.pose(0), start);
    expect(motion.pose(1).opacity, 0);
  });

  testWidgets('menu respects reduced motion and a manual full-motion choice', (
    tester,
  ) async {
    _phone(tester);
    final prefs = Preferences()..motion = 'reduced';
    await tester.pumpWidget(
      ScentCueApp(
        prefs: prefs,
        store: _Disk().store,
        catalogue: OfflineCatalogue.basic,
      ),
    );
    await tester.pumpAndSettle();
    final motion = tester
        .widget<ScentCueNavigationBar>(find.byType(ScentCueNavigationBar))
        .motion;
    await tester.tap(_nav('Explorar'));
    await tester.pump();
    expect(motion.clock.value, 1);
    expect(motion.clock.isAnimating, isFalse);
    await prefs.update(movement: 'full');
    await tester.pumpAndSettle();
    await tester.tap(_nav('Desejos'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 190));
    expect(motion.clock.isAnimating, isTrue);
    expect(motion.glow, greaterThan(.8));
    await tester.pumpAndSettle();
    expect(motion.pose(2).dx, 0);
  });

  testWidgets(
    'photographic cover opens the exact credited version with its notes',
    (tester) async {
      _phone(tester);
      final records = covers(full);
      expect(records.length, 3);
      expect(
        records.every((e) => e.photo?.depiction == PhotoDepiction.bottle),
        isTrue,
      );
      expect(records.first.concentration, 'EDP');
      expect(records.first.pyramid?.heart, ['Jasmim', 'Rosa']);
      await tester.pumpWidget(
        ScentCueApp(
          catalogue: full,
          store: (load: () async => [], save: (_) async {}),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byTooltip('Abrir ficha'));
      expect(find.text('Fotografia por confirmar'), findsNothing);
      expect(find.text('FOTOGRAFIA DO FRASCO'), findsOneWidget);
      expect(find.text('Crédito da imagem'), findsOneWidget);
      await _tap(tester, find.text('Voltar à Prateleira'));
      await tester.drag(find.byType(PageView), const Offset(-290, 0));
      await tester.pumpAndSettle();
      expect(find.text('Santal 33'), findsOneWidget);
    },
  );

  testWidgets(
    'a nota abre resultados e limpar recupera todas as edições sem duplicados',
    (tester) async {
      _phone(tester);
      await tester.pumpWidget(
        ScentCueApp(
          catalogue: full,
          store: (load: () async => [], save: (_) async {}),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Rosa'));
      final count = full.search('', include: {'Rosa'}).length;
      expect(find.text('${catalogueCount(count)} RESULTADOS'), findsOneWidget);
      await _tap(tester, find.text('Limpar filtros'));
      expect(
        find.text('${catalogueCount(full.perfumes.length)} RESULTADOS'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a montra de uma coleção pessoal mantém a rotação e identifica o estudo',
    (tester) async {
      _phone(tester);
      const item = CollectionEntry(
        id: 'mine',
        catalogId: 'armaf',
        destination: Destination.collection,
      );
      await tester.pumpWidget(
        ScentCueApp(
          catalogue: OfflineCatalogue.basic,
          store: (load: () async => [item], save: (_) async {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ShelfStage), findsOneWidget);
      expect(find.byType(BottlePicture), findsOneWidget);
      await _tap(tester, find.byType(BottlePicture));
      expect(find.text('Estudo 3D'), findsOneWidget);
      expect(find.byType(BottleShowcase), findsOneWidget);
      expect(find.byType(ExpansionTile), findsNothing);
    },
  );

  test('o rasto retoma da posição visível e assenta no último destino', () {
    final motion = ScentCueTabMotion(const TestVSync());
    addTearDown(motion.dispose);
    motion.select(2);
    motion.clock.value = .36;
    final inFlight = motion.head;
    final glow = motion.glow;
    expect(inFlight.dx, allOf(greaterThan(0), lessThan(2)));
    expect(inFlight.dy, lessThan(0));
    motion.select(1);
    expect((motion.head - inFlight).distance, lessThan(1e-8));
    expect(motion.glow, closeTo(glow, 1e-8));
    expect(motion.panelOffset.dx, lessThan(0));
    motion.clock.value = 1;
    expect(motion.head, const Offset(1, 0));
    expect(motion.panelOffset, Offset.zero);
    expect(motion.panelOpacity, 1);
  });

  test('pesquisa sem acentos e com vários termos', () {
    expect(OfflineCatalogue.basic.search('hermes designer').single.id, 'terre');
    expect(OfflineCatalogue.basic.search('diptyque tam').single.id, 'tam-dao');
    expect(OfflineCatalogue.basic.search('inválido'), isEmpty);
  });

  test('o catálogo offline conserva versões, IDs e facetas independentes', () {
    expect(full.perfumes.length, greaterThan(5000));
    expect(full.brands.length, greaterThan(350));
    expect(full.byId.length, full.perfumes.length);
    expect(full.byId['armaf']?.assetId, 'armaf');
    expect(full.byId['terre']?.assetId, 'terre');
    expect(full.byId['aventus']?.assetId, 'aventus');
    expect(
      full.search('tam dao diptyque').map((item) => item.concentration),
      containsAll(['EDT', 'EDP']),
    );
    final perfume = full.search(
      'guidance',
      filters: (brand: 'amouage', segment: 'Nicho', origin: arabianPerfumery),
    );
    expect(
      perfume.map((item) => item.name),
      containsAll(['Guidance', 'Guidance 46']),
    );
    expect(
      perfume.every((item) => item.country == 'Omã' && item.arabian),
      true,
    );
  });

  test(
    'as fotografias são assets com licença e não passam para outra versão',
    () async {
      final photos = await BottlePhoto.load();
      expect(photos, isNotEmpty);
      final assets = <String>{};
      for (final item in photos.entries) {
        final photo = item.value;
        expect(full.byId[item.key]?.photo?.asset, photo.asset);
        expect(assets.add(photo.asset), isTrue);
        expect(photo.author, isNotEmpty);
        expect(Uri.parse(photo.licenseUrl).host, 'creativecommons.org');
        expect(Uri.parse(photo.sourceUrl).scheme, 'https');
        expect(
          (await rootBundle.load(photo.asset)).lengthInBytes,
          greaterThan(0),
        );
      }
      expect(
        full
            .byId['scento-narciso-rodriguez-for-her-eau-de-parfum']
            ?.photo
            ?.depiction,
        PhotoDepiction.bottle,
      );
      expect(full.byId['scento-narciso-rodriguez-for-her']?.photo, isNull);
      expect(
        full
            .byId['scento-armani-acqua-di-gio-eau-de-toilette']
            ?.photo
            ?.depiction,
        PhotoDepiction.packaging,
      );
    },
  );

  testWidgets('Explorar filtra fotografias e distingue embalagem de frasco', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(ScentCueApp(store: _Disk().store, catalogue: full));
    await tester.pumpAndSettle();
    await _tap(tester, _nav('Explorar'));
    await _tap(tester, find.text('Com fotografia'));
    expect(find.text('Limpar filtros'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'acqua di gio');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Acqua di Giò Eau de Toilette'));
    expect(find.text('FOTOGRAFIA DA EMBALAGEM'), findsOneWidget);
    expect(find.text('SILHUETA ILUSTRATIVA'), findsNothing);
    await _tap(tester, find.text('Crédito da imagem'));
    expect(find.text('Imagem original'), findsOneWidget);
    expect(find.text('Open Beauty Facts · CC BY-SA 3.0'), findsOneWidget);
  });

  testWidgets(
    'Explorar combina marcas, nicho e tradição e guarda um perfume importado',
    (tester) async {
      _phone(tester);
      final disk = _Disk();
      await tester.pumpWidget(ScentCueApp(store: disk.store, catalogue: full));
      await tester.pumpAndSettle();
      await _tap(tester, _nav('Explorar'));
      expect(find.byType(CatalogTile).evaluate().length, lessThan(25));
      await _tap(tester, find.text('Marcas A–Z'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Pesquisar marcas'),
        'amouage',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Amouage'));
      await _tap(tester, find.text('Segmento'));
      await _tap(tester, find.text('Nicho'));
      await _tap(tester, find.text('Origem ou tradição'));
      await _tap(tester, find.text(arabianPerfumery));
      await tester.enterText(
        find.widgetWithText(TextField, 'Pesquisar perfumes'),
        'guidance',
      );
      await tester.pumpAndSettle();
      expect(find.text('2 RESULTADOS'), findsOneWidget);
      await _tap(tester, find.text('Guidance'));
      expect(find.text('Omã'), findsOneWidget);
      await _tap(tester, find.text('Guardar perfume'));
      await _tap(tester, find.text('Desejos'));
      await _tap(tester, find.text('Guardar em Desejos'));
      expect(
        find.text('Guidance guardado na lista de desejos.'),
        findsOneWidget,
      );
      expect(disk.data.last['catalogId'], 'scento-amouage-guidance');
      expect(disk.data.last['name'], 'Guidance');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(ScentCueApp(store: disk.store, catalogue: full));
      await tester.pumpAndSettle();
      await _tap(tester, _nav('Desejos'));
      await tester.scrollUntilVisible(find.text('Guidance'), 250);
      await _tap(tester, find.text('Guidance'));
      expect(find.text('Omã'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a ficha mantém a posição e a seleção da prateleira', (
    tester,
  ) async {
    _phone(tester, const Size(360, 640));
    await tester.pumpWidget(
      ScentCueApp(store: _Disk().store, catalogue: OfflineCatalogue.basic),
    );
    await tester.pumpAndSettle();
    final item = find.text('Terre d’Hermès');
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(item);
    await tester.tap(item);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('Voltar à Prateleira'), findsOneWidget);
    expect(find.text('VISTA 3 DE 3'), findsOneWidget);
    final vista = find.byKey(const ValueKey('bottle-rotation-surface'));
    await tester.ensureVisible(vista);
    await tester.drag(vista, const Offset(95, 0));
    await tester.pumpAndSettle();
    expect(find.text('VISTA 2 DE 3'), findsOneWidget);
    expect(find.byTooltip('Imagem anterior'), findsNothing);
    await _tap(tester, find.text('Voltar à Prateleira'));
    expect(tester.getTopLeft(item), before);
    expect(
      find.ancestor(
        of: find.text('Selecionado'),
        matching: find.byWidgetPredicate((w) => w is Visibility && w.visible),
      ),
      findsOneWidget,
    );
    await _tap(tester, find.byTooltip('Mudar para Dia'));
    expect(find.byTooltip('Mudar para Noite'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'toques rápidos preservam pesquisa e posição sem bloquear a barra',
    (tester) async {
      _phone(tester, const Size(360, 640));
      await tester.pumpWidget(
        ScentCueApp(store: _Disk().store, catalogue: OfflineCatalogue.basic),
      );
      await tester.pumpAndSettle();
      final perfume = find.text('Terre d’Hermès');
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -180),
      );
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(perfume);
      await _tap(tester, _nav('Explorar'));
      await tester.enterText(find.byType(TextField), 'Diptyque');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Tam Dao'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Tam Dao'), findsOneWidget);

      await tester.tap(_nav('Desejos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
      await tester.tap(_nav('Prateleira'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(perfume), before);
      await _tap(tester, _nav('Explorar'));
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Diptyque',
      );
      expect(find.text('Tam Dao'), findsOneWidget);
      expect(find.text('Aventus'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('o rasto e a ficha mantêm os tempos definidos', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      ScentCueApp(store: _Disk().store, catalogue: OfflineCatalogue.basic),
    );
    await tester.pumpAndSettle();
    await tester.tap(_nav('Desejos'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    final navigation = tester.widget<ScentCueNavigationBar>(
      find.byType(ScentCueNavigationBar),
    );
    expect(navigation.motion.clock.isAnimating, true);
    expect(navigation.motion.clock.value, closeTo(220 / 630, .03));
    expect(navigation.motion.head.dy, lessThan(0));
    await tester.pumpAndSettle();
    expect(navigation.motion.head, const Offset(2, 0));
    expect(find.text('Aventus'), findsOneWidget);

    await tester.tap(find.text('Aventus'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final route = ModalRoute.of(tester.element(find.text('Voltar a Desejos')))!;
    expect(route.animation!.status, AnimationStatus.forward);
    expect(route.animation!.value, closeTo(120 / 1500, .03));
    await tester.pumpAndSettle();
  });

  testWidgets('a confirmação percorre a trajetória até ao fim', (tester) async {
    double? progress;
    await tester.pumpWidget(
      MotionBeat(
        duration: const Duration(milliseconds: 600),
        child: const SizedBox.shrink(),
        builder: (_, value, child) {
          progress = value;
          return child!;
        },
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(progress, closeTo(.25, .02));
    await tester.pumpAndSettle();
    expect(progress, 1);
  });

  testWidgets('pesquisa, abre e guarda pela ficha em Desejos e reabre', (
    tester,
  ) async {
    _phone(tester);
    final disk = _Disk();
    await tester.pumpWidget(
      ScentCueApp(store: disk.store, catalogue: OfflineCatalogue.basic),
    );
    await tester.pumpAndSettle();
    await _tap(tester, _nav('Explorar'));
    await tester.enterText(find.byType(TextField), 'encre noire');
    await tester.pumpAndSettle();
    expect(find.text('Tam Dao'), findsNothing);
    await _tap(tester, find.text('Encre Noire'));
    expect(find.text('Voltar a Explorar'), findsOneWidget);
    expect(find.text('Fotografia por confirmar'), findsOneWidget);
    expect(find.byType(BottleViewer), findsNothing);
    await _tap(tester, find.text('Guardar perfume'));
    await _tap(tester, find.text('Desejos'));
    await _enter(tester, 'Volume (ml)', '100');
    expect(_field('Preço-alvo (€)'), findsOneWidget);
    await _tap(tester, find.text('Guardar em Desejos'));
    expect(find.text('Encre Noire'), findsOneWidget);
    expect(
      find.text('Encre Noire guardado na lista de desejos.'),
      findsOneWidget,
    );
    expect(disk.data.last['priceCents'], isNull);
    expect(disk.data.last['example'], false);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      ScentCueApp(store: disk.store, catalogue: OfflineCatalogue.basic),
    );
    await tester.pumpAndSettle();
    await _tap(tester, _nav('Desejos'));
    await _tap(tester, find.text('Encre Noire'));
    expect(find.text('Pesquisar no Google'), findsOneWidget);
    expect(find.text('48,50 €'), findsNothing);
    expect(find.textContaining('100 ml'), findsOneWidget);
    expect(find.text('Voltar a Desejos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('entrada manual valida campos e confirma só depois de guardar', (
    tester,
  ) async {
    _phone(tester, const Size(360, 690));
    final disk = _Disk();
    await tester.pumpWidget(
      ScentCueApp(store: disk.store, catalogue: OfflineCatalogue.basic),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.byTooltip('Adicionar perfume'));
    await _tap(tester, find.text('Entrada manual'));
    await _enter(tester, 'Volume (ml)', '0');
    expect(_field('Preço pago (€)'), findsOneWidget);
    final save = find.text('Guardar em Coleção');
    await _tap(tester, save);
    expect(find.text('Indica o nome do perfume.'), findsOneWidget);
    expect(find.textContaining('Indica um volume entre'), findsOneWidget);

    await _enter(tester, 'Nome do perfume', '  Mar de Cedro  ');
    await _enter(tester, 'Marca (opcional)', 'Oficina');
    await _enter(tester, 'Volume (ml)', '30');

    disk.fail = true;
    await _tap(tester, save);
    expect(find.textContaining('Não foi possível guardar'), findsOneWidget);
    expect(disk.data.length, 3);

    disk.fail = false;
    disk.gate = Completer<void>();
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('A guardar…'), findsOneWidget);
    expect(find.byType(ScentCueSpinner), findsOneWidget);
    expect(find.byType(BottleArrival), findsNothing);
    expect(disk.data.length, 3);
    disk.gate!.complete();
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ShelfStage),
        matching: find.text('Mar de Cedro'),
      ),
      findsOneWidget,
    );
    expect(find.text('Mar de Cedro guardado na coleção.'), findsOneWidget);
    expect(find.byType(BottleArrival), findsOneWidget);
    expect(disk.data.last['priceCents'], isNull);
    expect(disk.data.last['catalogId'], isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a montra roda com arrasto sem setas e mantém scroll vertical', (
    tester,
  ) async {
    _phone(tester);
    final pages = (await tester.runAsync(loadTurntable))!;
    await tester.pumpWidget(
      MaterialApp(
        theme: SteelPalette.night.toTheme(),
        home: Scaffold(
          body: ListView(
            children: [
              BottleViewer(
                name: 'Armaf',
                assetId: 'armaf',
                turntableLoader: () async => pages,
              ),
              const SizedBox(height: 800),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final visor = find.byKey(const ValueKey('bottle-rotation-surface'));
    expect(visor, findsOneWidget);
    expect(find.text('360°'), findsOneWidget);
    expect(find.text('Ver imagens'), findsNothing);
    expect(find.byTooltip('Rodar à direita'), findsNothing);
    final top = tester.getTopLeft(visor);
    await tester.drag(visor, const Offset(130, 0));
    await tester.pumpAndSettle();
    final frames = tester.widgetList<TurntableFrame>(
      find.byType(TurntableFrame),
    );
    expect(
      frames.map((frame) => frame.index).toSet().single,
      isNot(turntableStartFrame),
    );
    expect(tester.getTopLeft(visor), top);

    final focus = tester.widgetList<Focus>(
      find.ancestor(of: visor, matching: find.byType(Focus)),
    );
    final target = focus.firstWhere((node) => node.onKeyEvent != null);
    final keyFocus = FocusNode();
    addTearDown(keyFocus.dispose);
    expect(
      target.onKeyEvent!(
        keyFocus,
        const KeyDownEvent(
          physicalKey: PhysicalKeyboardKey.home,
          logicalKey: LogicalKeyboardKey.home,
          timeStamp: Duration.zero,
        ),
      ),
      KeyEventResult.handled,
    );
    await tester.pumpAndSettle();
    expect(find.byType(TurntableFrame), findsNothing);

    await tester.drag(visor, const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(visor).dy, lessThan(top.dy));
  });

  testWidgets('uma falha no atlas mantém a capa da montra', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: SteelPalette.day.toTheme(),
        home: Scaffold(
          body: BottleViewer(
            name: 'Armaf',
            assetId: 'armaf',
            turntableLoader: () async => throw const FormatException('atlas'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('showcase-stage')), findsOneWidget);
    expect(find.text('360°'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'as notas revelam em sequência e permitem voltar atrás no estudo',
    (tester) async {
      _phone(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: SteelPalette.night.toTheme(),
          home: const Scaffold(
            body: ScentNotes(
              notes: ['Limão', 'Abacaxi', 'Bétula', 'Almíscar'],
              inspectMotion: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final timeline = find.byKey(const ValueKey('note-motion-timeline'));
      double alpha(int note) => tester
          .widget<Opacity>(find.byKey(ValueKey('note-image-$note')))
          .opacity;
      expect(alpha(1), 1);
      expect(alpha(4), 1);
      tester.widget<Slider>(timeline).onChanged!(.28);
      await tester.pump();
      expect(alpha(1), greaterThan(.14));
      expect(alpha(4), .14);
      tester.widget<Slider>(timeline).onChanged!(0);
      await tester.pump();
      expect(alpha(1), .14);
      await tester.tap(find.text('1×'));
      await tester.tap(find.text('Repetir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 310));
      expect(alpha(4), .14);
      await tester.pumpAndSettle();
      expect(alpha(4), 1);
    },
  );

  testWidgets('a segunda linha só entra depois de aparecer no scroll', (
    tester,
  ) async {
    _phone(tester, const Size(390, 430));
    await tester.pumpWidget(
      MaterialApp(
        theme: SteelPalette.night.toTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(height: 254),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: ScentNotes(
                    notes: ['Limão', 'Abacaxi', 'Bétula', 'Almíscar'],
                  ),
                ),
                SizedBox(height: 270),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    double alpha(int note) => tester
        .widget<Opacity>(find.byKey(ValueKey('note-image-$note')))
        .opacity;
    expect(alpha(1), 1);
    expect(alpha(2), 1);
    expect(alpha(3), .14);
    expect(alpha(4), .14);

    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(160);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(alpha(3), greaterThan(alpha(4)));
    expect(alpha(4), lessThan(1));
    expect(alpha(1), 1);
    await tester.pump(const Duration(milliseconds: 400));
    expect(alpha(4), lessThan(1));
    await tester.pumpAndSettle();
    expect(alpha(3), 1);
    expect(alpha(4), 1);

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 130));
    await tester.pumpAndSettle();
    expect(alpha(4), 1);
  });

  testWidgets('a luz da montra assenta sem mover o visor', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: SteelPalette.night.toTheme(),
        home: const Scaffold(
          body: BottleShowcase(
            photo: SizedBox.expand(),
            render: null,
            interactive: true,
          ),
        ),
      ),
    );
    final stage = find.byKey(const ValueKey('showcase-stage'));
    final light = find.byKey(const ValueKey('showcase-arrival-light'));
    final rect = tester.getRect(stage);
    await tester.pump(const Duration(milliseconds: 1600));
    expect(light, findsOneWidget);
    expect(tester.getRect(stage), rect);
    await tester.pump(const Duration(milliseconds: 750));
    expect(light, findsNothing);
    expect(tester.getRect(stage), rect);

    expect(find.text('360°'), findsOneWidget);
  });

  testWidgets('a ficha normal revela as notas sem mostrar o inspetor', (
    tester,
  ) async {
    _phone(tester, const Size(320, 640));
    await tester.pumpWidget(
      MaterialApp(
        theme: SteelPalette.day.toTheme(),
        home: const Scaffold(body: ScentNotes(notes: ['Limão', 'Almíscar'])),
      ),
    );
    final firstNote = find.byKey(const ValueKey('note-image-1'));
    expect(tester.widget<Opacity>(firstNote).opacity, lessThan(1));
    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(firstNote).opacity, 1);
    expect(find.text('Almíscar'), findsOneWidget);
    expect(find.byType(Slider), findsNothing);
  });

  testWidgets('a pirâmide separa saída, coração e fundo por linhas', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: SteelPalette.night.toTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: ScentNotes(
              notes: ['Limão', 'Bergamota', 'Maçã', 'Abacaxi', 'Bétula'],
              pyramid: NotePyramid(
                top: ['Limão', 'Bergamota', 'Maçã'],
                heart: ['Abacaxi'],
                base: ['Bétula'],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pirâmide olfativa'), findsOneWidget);
    expect(
      find.text('A fonte não separa saída, coração e fundo.'),
      findsNothing,
    );
    final top = tester.getTopLeft(find.text('SAÍDA')).dy;
    final heart = tester.getTopLeft(find.text('CORAÇÃO')).dy;
    final base = tester.getTopLeft(find.text('FUNDO')).dy;
    expect(top, lessThan(heart));
    expect(heart, lessThan(base));
    // Every note in every phase renders as a card, never as a tag.
    for (var i = 1; i <= 5; i++) {
      expect(find.byKey(ValueKey('note-image-$i')), findsOneWidget);
    }
    expect(find.byType(ScentCueTag), findsNothing);
    expect(find.text('Maçã'), findsOneWidget);
    final abacaxi = tester.getTopLeft(find.text('Abacaxi')).dy;
    expect(abacaxi, greaterThan(heart));
    expect(abacaxi, lessThan(base));
    expect(find.text('01'), findsNothing);
  });

  test('o catálogo traz a pirâmide da fonte que a separa', () async {
    final aventus = full.byId['aventus']!;
    expect(aventus.pyramid!.top.first, 'Limão');
    expect(aventus.pyramid!.heart, contains('Abacaxi'));
    expect(aventus.pyramid!.base, contains('Bétula'));
    expect(full.byId['terre']!.pyramid, isNull);
  });

  test('a pesquisa externa inclui marca, nome, concentração e volume', () {
    final uri = perfumeSearchUri(
      name: 'Terre d’Hermès & Co',
      house: 'Hermès',
      concentration: 'EDT',
      volume: 100,
    );
    expect(uri.scheme, 'https');
    expect(uri.host, 'www.google.com');
    expect(uri.path, '/search');
    expect(
      uri.queryParameters['q'],
      'Hermès Terre d’Hermès & Co EDT 100 ml perfume',
    );
    expect(uri.queryParameters.length, 1);
  });
}
