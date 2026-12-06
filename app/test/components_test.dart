import 'package:scent_cue/component_gallery.dart';
import 'package:scent_cue/src/component_lab/motion_inspector.dart';
import 'package:scent_cue/src/components/component_motion.dart';
import 'package:scent_cue/src/components/component_theme.dart';
import 'package:scent_cue/src/components/controls.dart';
import 'package:scent_cue/src/components/surfaces.dart';
import 'package:scent_cue/src/steel_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {SteelPalette palette = SteelPalette.night}) =>
    MaterialApp(
      theme: palette.toTheme(),
      home: Scaffold(body: Center(child: child)),
    );

void _room(WidgetTester tester, [Size size = const Size(800, 1400)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

double _contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return first >= second
      ? (first + .05) / (second + .05)
      : (second + .05) / (first + .05);
}

void main() {
  test('as curvas assentam e recuar repõe o mesmo fotograma', () {
    const lit = {
      ScentCueMotion.contact,
      ScentCueMotion.choice,
      ScentCueMotion.notice,
      ScentCueMotion.panel,
      ScentCueMotion.decision,
      ScentCueMotion.confirmation,
      ScentCueMotion.complete,
    };
    for (final motion in ScentCueMotion.values) {
      final before = motion.sample(.28);
      final rest = motion.sample(1);
      expect(rest.resting, isTrue, reason: motion.label);
      if (lit.contains(motion)) {
        expect(motion.sample(.44).gleam, greaterThan(0), reason: motion.label);
      }
      final back = motion.sample(.28);
      expect(
        [back.dx, back.dy, back.scale, back.opacity, back.gleam],
        [before.dx, before.dy, before.scale, before.opacity, before.gleam],
      );
      expect(motion.phases.first.$1, 0);
      expect(motion.phases.last.$1, 1);
    }
    expect(ScentCueMotion.contact.sample(.382).dy, closeTo(2, .001));
    for (final exit in CueExit.values) {
      expect(exit.sample(0).resting, isTrue);
      expect(exit.sample(1).opacity, 0);
    }
  });

  test('só a seleção se desloca de lado; a falha não abana', () {
    for (final motion in ScentCueMotion.values) {
      if (motion == ScentCueMotion.choice) continue;
      for (var t = 0.0; t <= 1; t += .02) {
        expect(motion.sample(t).dx, 0, reason: '${motion.label} em $t');
      }
    }
    final alert = ScentCueMotion.alert;
    expect(alert.sample(.24).scale, lessThan(1));
    expect(alert.sample(.5).scale, greaterThan(1));
  });

  test('a frequência decide a duração', () {
    int ms(ScentCueMotion motion) => motion.milliseconds;
    expect(ms(ScentCueMotion.contact), lessThan(ms(ScentCueMotion.panel)));
    expect(ms(ScentCueMotion.choice), lessThan(ms(ScentCueMotion.panel)));
    expect(ms(ScentCueMotion.menu), lessThanOrEqualTo(170));
    expect(ms(ScentCueMotion.panel), lessThan(ms(ScentCueMotion.decision)));
    expect(
      ms(ScentCueMotion.decision),
      lessThan(ms(ScentCueMotion.confirmation)),
    );
  });

  testWidgets('a mesa abranda, pausa, recua e repete sem acumular animações', (
    tester,
  ) async {
    _room(tester);
    await tester.pumpWidget(_app(const MotionInspector()));
    await tester.tap(find.text('¼×'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Repetir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 460));
    final slider = find.byType(Slider);
    final before = tester.widget<Slider>(slider).value;
    expect(before, closeTo(.25, .02));
    await tester.tap(find.text('Pausar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widget<Slider>(slider).value, before);
    final bounds = tester.getRect(slider);
    await tester.tapAt(bounds.centerLeft + const Offset(17, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, lessThan(before));
    await tester.tap(find.text('Repetir'));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, 1);
    await tester.tap(find.byTooltip('Saltar para Resposta'));
    await tester.pump();
    expect(tester.widget<Slider>(slider).value, closeTo(.44, .01));
    expect(find.textContaining('202 / 460 ms · Resposta'), findsOneWidget);
    for (final study in cueStudies) {
      await tester.tap(find.widgetWithText(ChoiceChip, study.label));
      await tester.pump();
      await tester.pump(study.duration * .5);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: study.label);
    }
  });

  testWidgets('a linha do tempo reproduz o mesmo fotograma ao recuar', (
    tester,
  ) async {
    Matrix4 pose() => tester
        .widgetList<Transform>(
          find.descendant(
            of: find.byType(ScentCueNotice),
            matching: find.byType(Transform),
          ),
        )
        .first
        .transform;
    Future<void> at(int ms) => tester.pumpWidget(
      _app(
        ScentCueScrub(
          elapsed: Duration(milliseconds: ms),
          child: const SizedBox(
            width: 300,
            child: ScentCueNotice(message: 'Sem resultados.', error: true),
          ),
        ),
      ),
    );
    await at(120);
    final early = pose();
    await at(400);
    expect(pose(), isNot(early));
    await at(120);
    expect(pose(), early);
    await at(0);
    expect(
      tester
          .widget<Opacity>(
            find
                .descendant(
                  of: find.byType(ScentCueNotice),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity,
      0,
    );
  });

  testWidgets('o skeleton e a ficha usam o mesmo espaço', (tester) async {
    const key = ValueKey('slot');
    Widget sample(bool loading) => ScentCueResultSlot(
      key: key,
      loading: loading,
      skeleton: true,
      title: 'Terre d’Hermès',
      detail: 'Hermès · Vetiver, cedro',
    );
    await tester.pumpWidget(_app(sample(true)));
    await tester.pump(const Duration(milliseconds: 220));
    final rect = tester.getRect(find.byKey(key));
    expect(find.text('Terre d’Hermès'), findsNothing);
    await tester.pumpWidget(_app(sample(false)));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(key)), rect);
    expect(find.text('Terre d’Hermès'), findsOneWidget);
  });

  for (final palette in [SteelPalette.day, SteelPalette.night]) {
    final mode = palette.dark ? 'Noite' : 'Dia';
    test('contraste dos controlos em $mode', () {
      final theme = palette.toTheme();
      final field = theme.inputDecorationTheme;
      final button = theme.filledButtonTheme.style!;
      expect(button.minimumSize!.resolve({})!.height, ScentCueTokens.target);
      expect(
        _contrast(
          button.foregroundColor!.resolve({})!,
          button.backgroundColor!.resolve({})!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(palette.muted, field.fillColor!),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(field.enabledBorder!.borderSide.color, field.fillColor!),
        greaterThanOrEqualTo(3),
      );
      expect(
        _contrast(field.focusedBorder!.borderSide.color, field.fillColor!),
        greaterThanOrEqualTo(3),
      );
    });

    testWidgets('a pesquisa limpa por teclado e por botão em $mode', (
      tester,
    ) async {
      final controller = TextEditingController();
      final updates = <String>[];
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          ScentCueSearchField(
            controller: controller,
            onChanged: updates.add,
            label: 'Pesquisar perfumes',
          ),
          palette: palette,
        ),
      );
      final field = find.byType(TextField);
      expect(find.byTooltip('Limpar pesquisa'), findsNothing);
      await tester.enterText(field, 'Cedro');
      await tester.pump();
      expect(find.byTooltip('Limpar pesquisa'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(controller.text, isEmpty);
      expect(updates, ['Cedro', '']);
      expect(find.byTooltip('Limpar pesquisa'), findsNothing);
      await tester.enterText(field, 'Vetiver');
      await tester.pump();
      await tester.tap(find.byTooltip('Limpar pesquisa'));
      await tester.pump();
      expect(updates, ['Cedro', '', 'Vetiver', '']);
      expect(controller.text, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('os segmentos adaptam-se à largura e preservam a escolha', (
    tester,
  ) async {
    var selected = 'Coleção';
    var enabled = true;
    late StateSetter update;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return SizedBox(
              width: 250,
              child: ScentCueSegments<String>(
                options: const {'Coleção': 'Coleção', 'Desejos': 'Desejos'},
                value: selected,
                onChanged: enabled
                    ? (value) => setState(() => selected = value)
                    : null,
              ),
            );
          },
        ),
      ),
    );
    final segments = find.byType(SegmentedButton<String>);
    expect(
      tester.widget<SegmentedButton<String>>(segments).direction,
      Axis.vertical,
    );
    await tester.tap(find.text('Desejos'));
    await tester.pumpAndSettle();
    expect(tester.widget<SegmentedButton<String>>(segments).selected, {
      'Desejos',
    });
    update(() => enabled = false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coleção'));
    await tester.pumpAndSettle();
    expect(selected, 'Desejos');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a espera rápida não pisca e a espera longa termina ao desmontar',
    (tester) async {
      final spinner = find.byType(ScentCueSpinner);
      await tester.pumpWidget(_app(const ScentCueWaitIndicator()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(spinner, findsNothing);
      await tester.pumpWidget(_app(const SizedBox()));
      await tester.pump(ScentCueTokens.wait);
      expect(spinner, findsNothing);
      await tester.pumpWidget(_app(const ScentCueWaitIndicator()));
      await tester.pump(ScentCueTokens.wait);
      expect(spinner, findsOneWidget);
      await tester.pumpWidget(_app(const SizedBox()));
      expect(spinner, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('menu, interruptor e slider preservam os contratos nativos', (
    tester,
  ) async {
    var segment = 'Designer';
    var enabled = false;
    var progress = .25;
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 280,
          child: StatefulBuilder(
            builder: (context, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownMenu<String>(
                  label: const Text('Segmento'),
                  initialSelection: segment,
                  onSelected: (value) => setState(() => segment = value!),
                  dropdownMenuEntries: const [
                    DropdownMenuEntry(value: 'Designer', label: 'Designer'),
                    DropdownMenuEntry(value: 'Nicho', label: 'Nicho'),
                  ],
                ),
                Switch(
                  value: enabled,
                  onChanged: (value) => setState(() => enabled = value),
                ),
                Slider(
                  value: progress,
                  onChanged: (value) => setState(() => progress = value),
                ),
                LinearProgressIndicator(value: progress),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(DropdownMenu<String>));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(MenuItemButton, 'Nicho').hitTestable(),
    );
    await tester.pumpAndSettle();
    expect(segment, 'Nicho');
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(enabled, isTrue);
    await tester.tap(find.byType(Slider));
    await tester.pumpAndSettle();
    expect(progress, closeTo(.5, .01));
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      progress,
    );
  });

  testWidgets('o diálogo devolve o resultado e repõe o foco', (tester) async {
    final opener = FocusNode();
    addTearDown(opener.dispose);
    String? result;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => FilledButton(
            focusNode: opener,
            onPressed: () async {
              result = await showScentCueDialog<String>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('A minha coleção'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, 'confirmado'),
                      child: const Text('Confirmar'),
                    ),
                  ],
                ),
              );
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    opener.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(result, 'confirmado');
    expect(opener.hasFocus, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('o menu ancorado escolhe por teclado e devolve o foco', (
    tester,
  ) async {
    _room(tester);
    var value = 'Sem ordenação';
    final chosen = <String>[];
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => ScentCueMenu<String>(
            tooltip: 'Ordenar perfumes',
            label: 'Ordenar',
            value: value,
            disabled: const {'Por nome'},
            options: const {
              'Sem ordenação': 'Sem ordenação',
              'Por marca': 'Por marca',
              'Por nome': 'Por nome',
              'Por data': 'Por data',
            },
            onSelected: (next) => setState(() {
              chosen.add(next);
              value = next;
            }),
          ),
        ),
      ),
    );
    final trigger = find.byType(OutlinedButton);
    await tester.tap(trigger);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // Options are usable while the entry is still playing.
    expect(find.text('Por marca'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Indisponível'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    // The disabled option is skipped.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(chosen, ['Por data']);
    expect(find.text('Ordenar · Por data'), findsOneWidget);
    final button = tester.widget<OutlinedButton>(trigger);
    expect(button.focusNode!.hasFocus, isTrue);
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('Por marca'), findsOneWidget, reason: 'a sair');
    await tester.pumpAndSettle();
    expect(find.text('Por marca'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Por marca'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Por marca'), findsNothing);
    expect(chosen, ['Por data']);
    expect(button.focusNode!.hasFocus, isTrue);

    // Rapid open/close/open ends open, without stale close callbacks.
    await tester.tap(trigger);
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(trigger);
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(find.text('Por marca'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Por marca'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a caixa ancorada fecha com Escape e pelo botão', (tester) async {
    _room(tester);
    await tester.pumpWidget(
      _app(
        ScentCuePopover(
          title: 'Fonte da ficha',
          trigger: (context, open, toggle, focusNode) => TextButton(
            focusNode: focusNode,
            onPressed: toggle,
            child: Text(open ? 'Fechar fonte' : 'Fonte da ficha'),
          ),
          child: const Text('Scento e Openfume.'),
        ),
      ),
    );
    await tester.tap(find.text('Fonte da ficha'));
    await tester.pumpAndSettle();
    expect(find.text('Scento e Openfume.'), findsOneWidget);
    expect(find.text('Fechar fonte'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Scento e Openfume.'), findsNothing);
    await tester.tap(find.text('Fonte da ficha'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
    expect(find.text('Scento e Openfume.'), findsNothing);
  });

  testWidgets('o progresso não avança sozinho e só conclui no fim real', (
    tester,
  ) async {
    var value = .5;
    late StateSetter update;
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 300,
          child: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return ScentCueProgress(value: value, label: 'Revisão');
            },
          ),
        ),
      ),
    );
    final semantics = tester.getSemantics(find.byType(ScentCueProgress));
    expect(semantics.value, '50%');
    await tester.pump(const Duration(seconds: 3));
    expect(tester.binding.hasScheduledFrame, isFalse);
    update(() => value = 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(find.byType(ScentCueProgress)).value, '100%');
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a decisão começa no cancelamento e só confirma por escolha', (
    tester,
  ) async {
    bool? answer;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => FilledButton(
            onPressed: () async => answer = await showScentCueDecision(
              context: context,
              title: 'Repor a bancada?',
              message: 'As escolhas voltam ao início.',
              confirmLabel: 'Repor',
              destructive: true,
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(answer, isFalse);
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(answer, isFalse);
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Repor'));
    await tester.pumpAndSettle();
    expect(answer, isTrue);
  });

  testWidgets('a barra não modal entra, sai e retoma sem saltar', (
    tester,
  ) async {
    var visible = false;
    var taps = 0;
    late StateSetter update;
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 320,
          child: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScentCueBar(visible: visible, message: 'Três escolhidos.'),
                  TextButton(
                    onPressed: () => taps++,
                    child: const Text('Continua ativo'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    expect(find.text('Três escolhidos.'), findsNothing);
    update(() => visible = true);
    await tester.pump(const Duration(milliseconds: 100));
    update(() => visible = false);
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.text('Três escolhidos.'), findsOneWidget);
    update(() => visible = true);
    await tester.pumpAndSettle();
    expect(find.text('Três escolhidos.'), findsOneWidget);
    await tester.tap(find.text('Continua ativo'));
    expect(taps, 1);
    update(() => visible = false);
    await tester.pump(CueExit.surface.duration ~/ 2);
    expect(find.text('Três escolhidos.'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Três escolhidos.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a confirmação desenha o visto e assenta', (tester) async {
    await tester.pumpWidget(
      _app(
        const SizedBox(
          width: 320,
          child: ScentCueConfirmation(message: 'Guardado na coleção.'),
        ),
      ),
    );
    expect(find.text('Guardado na coleção.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  for (final night in [false, true]) {
    testWidgets(
      'a bancada cabe num ecrã pequeno em ${night ? 'Noite' : 'Dia'}',
      (tester) async {
        _room(tester, const Size(360, 740));
        await tester.pumpWidget(const ComponentGallery());
        await tester.pumpAndSettle();
        if (!night) {
          await tester.tap(find.text('Dia').first);
          await tester.pumpAndSettle();
        }
        final scroll = find.byType(Scrollable).first;
        for (final label in [
          'Juntar amostra',
          'Ordenar · Sem ordenação',
          'Validar campo',
          'Só com fotografia',
          'Volume do frasco',
          'Concluir amostra',
          'Abrir ficha',
          'Guardar perfume',
        ]) {
          await tester.scrollUntilVisible(
            find.text(label),
            300,
            scrollable: scroll,
          );
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('a bancada só confirma depois da gravação simulada', (
    tester,
  ) async {
    final confirmed = find.descendant(
      of: find.byType(SnackBar),
      matching: find.byType(ScentCueConfirmation),
    );
    _room(tester, const Size(390, 900));
    await tester.pumpWidget(const ComponentGallery());
    await tester.pumpAndSettle();
    final scroll = find.byType(Scrollable).first;
    final save = find.widgetWithText(FilledButton, 'Guardar perfume');
    await tester.scrollUntilVisible(save, 300, scrollable: scroll);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('A guardar…'), findsOneWidget);
    expect(confirmed, findsNothing);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(confirmed, findsOneWidget);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(confirmed, findsNothing);

    final fail = find.text('Falha').last;
    await tester.ensureVisible(fail);
    await tester.pumpAndSettle();
    await tester.tap(fail);
    await tester.pumpAndSettle();
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível guardar. Nada mudou.'), findsOneWidget);
    await tester.ensureVisible(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tentar novamente'));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(find.text('Não foi possível guardar. Nada mudou.'), findsNothing);
    expect(confirmed, findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('uma resposta antiga não substitui a ficha atual', (
    tester,
  ) async {
    _room(tester, const Size(390, 900));
    await tester.pumpWidget(const ComponentGallery());
    await tester.pumpAndSettle();
    final scroll = find.byType(Scrollable).first;
    final open = find.text('Abrir ficha');
    await tester.scrollUntilVisible(open, 300, scrollable: scroll);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Falha').at(1));
    await tester.pump();
    await tester.tap(open);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Ficha'));
    await tester.pump();
    await tester.tap(open);
    await tester.pump(const Duration(milliseconds: 700));
    // The first (failing) answer was due now and must be ignored.
    expect(find.text('Não foi possível ler a ficha.'), findsNothing);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Terre d’Hermès'), findsOneWidget);
  });
}
