import 'package:material_ui/material_ui.dart';

import '../components/component_motion.dart';
import '../components/controls.dart';
import '../components/surfaces.dart';
import '../steel_theme.dart';

/// One inspected gesture: real components on a shared, seekable timeline.
class CueStudy {
  const CueStudy({
    required this.label,
    required this.use,
    required this.duration,
    required this.phases,
    required this.build,
    this.pressed = false,
  });

  final String label, use;
  final bool pressed;
  final Duration duration;
  final List<(int, String)> phases;
  final Widget Function(BuildContext context, Duration elapsed) build;

  String phaseAt(Duration elapsed) {
    var label = phases.first.$2;
    for (final (at, name) in phases) {
      if (elapsed.inMilliseconds >= at) label = name;
    }
    return label;
  }
}

List<(int, String)> _phases(ScentCueMotion motion, [int delay = 0]) => [
  if (delay > 0) (0, 'Espera'),
  for (final (at, label) in motion.phases)
    ((delay + at * motion.milliseconds).round(), label),
];

const _sort = {
  'Sem ordenação': 'Sem ordenação',
  'Por marca': 'Por marca',
  'Por nome': 'Por nome',
};

final List<CueStudy> cueStudies = [
  CueStudy(
    label: 'Pressão',
    use: 'Frequente. Responde no contacto, sem antecipação, e volta em 105 ms.',
    duration: ScentCueMotion.contact.duration,
    phases: _phases(ScentCueMotion.contact),
    pressed: true,
    build: (context, _) => Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilledButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Guardar perfume'),
        ),
        OutlinedButton(onPressed: () {}, child: const Text('Ver notas')),
        IconButton(
          tooltip: 'Fontes',
          onPressed: () {},
          icon: const Icon(Icons.info_outline, size: 19),
        ),
      ],
    ),
  ),
  CueStudy(
    label: 'Seleção',
    use: 'Frequente. O estado muda logo; o rótulo desliza e assenta.',
    duration: ScentCueMotion.choice.duration,
    phases: _phases(ScentCueMotion.choice),
    build: (context, _) => SizedBox(
      width: 300,
      child: ScentCueSegments<String>(
        options: const {'Coleção': 'Coleção', 'Desejos': 'Desejos'},
        value: 'Desejos',
        onChanged: (_) {},
      ),
    ),
  ),
  CueStudy(
    label: 'Menu',
    use: 'Frequente. Abre junto ao botão; a escolha aplica-se antes de fechar.',
    duration: scentCueMenuHold + CueExit.menu.duration,
    phases: [
      (0, 'Resposta'),
      (114, 'Assentamento'),
      (170, 'Foco'),
      (scentCueMenuHold.inMilliseconds, 'Escolha e saída'),
      (scentCueMenuHold.inMilliseconds + CueExit.menu.milliseconds, 'Fechado'),
    ],
    build: (context, elapsed) => SizedBox(
      width: 232,
      child: CueVisual(
        frame: scentCueMenuFrame(elapsed),
        child: ScentCueAnchoredSurface(
          child: ScentCueMenuList<String>(
            options: _sort,
            value: elapsed >= scentCueMenuHold ? 'Por marca' : 'Sem ordenação',
            highlight: elapsed.inMilliseconds >= 170 ? 'Por marca' : null,
            onSelected: (_) {},
          ),
        ),
      ),
    ),
  ),
  CueStudy(
    label: 'Superfície',
    use: 'Ocasional. O modal sobe 9 px, passa 1 px e assenta.',
    duration: ScentCueMotion.panel.duration,
    phases: _phases(ScentCueMotion.panel),
    build: (context, _) => FittedBox(
      fit: BoxFit.scaleDown,
      child: ScentCueBeat(
        motion: ScentCueMotion.panel,
        onMount: true,
        edge: false,
        child: AlertDialog(
          insetPadding: EdgeInsets.zero,
          title: const Text('Notas olfativas'),
          content: const Wrap(
            spacing: 8,
            children: [
              ScentCueTag('Bergamota'),
              ScentCueTag('Cedro'),
              ScentCueTag('Almíscar'),
            ],
          ),
          actions: [TextButton(onPressed: () {}, child: const Text('Fechar'))],
        ),
      ),
    ),
  ),
  CueStudy(
    label: 'Decisão',
    use: 'Rara e importante. Recolhe-se antes de subir, com mais presença.',
    duration: ScentCueMotion.decision.duration,
    phases: _phases(ScentCueMotion.decision),
    build: (context, _) => FittedBox(
      fit: BoxFit.scaleDown,
      child: ScentCueDecisionDialog(
        title: 'Repor a bancada?',
        message: 'As escolhas da demonstração voltam ao início.',
        confirmLabel: 'Repor',
        destructive: true,
        onAnswer: (_) {},
      ),
    ),
  ),
  CueStudy(
    label: 'Aviso',
    use: 'Resultado vazio. Sobe no lugar do conteúdo e assenta.',
    duration: const Duration(milliseconds: 260),
    phases: _phases(ScentCueMotion.notice),
    build: (context, _) => const SizedBox(
      width: 320,
      child: ScentCueNotice(message: 'Não há perfumes nesta seleção.'),
    ),
  ),
  CueStudy(
    label: 'Falha',
    use: 'Falha recuperável. O ícone recolhe e ergue-se; o ecrã não abana.',
    duration: const Duration(milliseconds: 400),
    phases: _phases(ScentCueMotion.alert, 60),
    build: (context, _) => SizedBox(
      width: 320,
      child: ScentCueNotice(
        message: 'Não foi possível ler a ficha.',
        error: true,
        action: TextButton(
          onPressed: () {},
          child: const Text('Tentar novamente'),
        ),
      ),
    ),
  ),
  CueStudy(
    label: 'Confirmação',
    use: 'Depois de guardar. O anel fecha e o visto pousa.',
    duration: ScentCueMotion.confirmation.duration,
    phases: _phases(ScentCueMotion.confirmation),
    build: (context, _) => SizedBox(
      width: 330,
      child: ScentCuePanel(
        child: ScentCueConfirmation(
          message: 'Terre d’Hermès guardado na coleção.',
        ),
      ),
    ),
  ),
  CueStudy(
    label: 'Progresso',
    use: 'Só com uma medida real. A barra chega e o brilho marca o fim.',
    duration: ScentCueProgress.travel + ScentCueMotion.complete.duration,
    phases: [
      (0, 'Contacto'),
      (ScentCueProgress.travel.inMilliseconds, 'Resposta'),
      (
        ScentCueProgress.travel.inMilliseconds +
            ScentCueMotion.complete.milliseconds,
        'Repouso',
      ),
    ],
    build: (context, _) => const SizedBox(
      width: 300,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text('Amostras revistas · 4 de 4'),
          ScentCueProgress(
            value: 1,
            previous: .75,
            label: 'Progresso da revisão de exemplo',
          ),
        ],
      ),
    ),
  ),
  CueStudy(
    label: 'Espera',
    use: 'Sem sinal antes de 120 ms. O brilho atravessa o cartão sem medir.',
    duration: const Duration(milliseconds: 1400),
    phases: [(0, 'Sem sinal'), (120, 'Espera visível')],
    build: (context, _) => const SizedBox(
      width: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [ScentCueWaitIndicator(), Text('A guardar…')],
          ),
          ScentCueResultSlot(
            loading: true,
            skeleton: true,
            title: '',
            detail: '',
          ),
        ],
      ),
    ),
  ),
];

class MotionInspector extends StatefulWidget {
  const MotionInspector({super.key});

  @override
  State<MotionInspector> createState() => _MotionInspectorState();
}

class _MotionInspectorState extends State<MotionInspector>
    with SingleTickerProviderStateMixin {
  // Opens at rest, so the stage first shows the component as it settles.
  late final _clock = AnimationController(
    vsync: this,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  var _study = cueStudies.firstWhere((s) => s.label == 'Confirmação');
  var _speed = 1.0;
  bool _layers = true;

  void _play({bool restart = false}) {
    if (restart || _clock.value >= 1) _clock.value = 0;
    _clock.duration = Duration(
      microseconds: (_study.duration.inMicroseconds / _speed).round(),
    );
    _clock.forward();
    setState(() {});
  }

  void _pause() {
    _clock.stop();
    setState(() {});
  }

  void _seek(int milliseconds) {
    _clock.stop();
    _clock.value = (milliseconds / _study.duration.inMilliseconds).clamp(0, 1);
    setState(() {});
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final total = _study.duration.inMilliseconds;
    return ScentCuePanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text('MESA DE MOTION', style: indexLabel(palette.accent)),
          Text('Gesto, resposta, repouso', style: editorial(palette.ink, 32)),
          Text(
            'Os componentes da app, parados numa linha do tempo comum. '
            'Escolhe um gesto, abranda, recua ou salta para uma fase.',
            style: TextStyle(color: palette.muted),
          ),
          Wrap(
            spacing: 7,
            runSpacing: 4,
            children: [
              for (final study in cueStudies)
                ChoiceChip(
                  label: Text(study.label),
                  selected: study == _study,
                  onSelected: (_) {
                    setState(() => _study = study);
                    _play(restart: true);
                  },
                ),
            ],
          ),
          Text(_study.use, style: TextStyle(color: palette.muted)),
          AnimatedBuilder(
            animation: _clock,
            builder: (context, _) {
              final elapsed = Duration(
                microseconds: (_clock.value * _study.duration.inMicroseconds)
                    .round(),
              );
              final now = elapsed.inMilliseconds;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Container(
                    key: const ValueKey('motion-stage'),
                    alignment: Alignment.center,
                    height: 230,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.canvas,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.line),
                    ),
                    // Inspection only: the stage takes no taps or focus.
                    child: ExcludeFocus(
                      child: IgnorePointer(
                        child: ExcludeSemantics(
                          child: ScentCueScrub(
                            elapsed: elapsed,
                            layers: _layers,
                            pressed: _study.pressed,
                            child: Builder(
                              builder: (context) =>
                                  _study.build(context, elapsed),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Slider(
                    value: _clock.value,
                    semanticFormatterCallback: (value) =>
                        '${(value * total).round()} milissegundos',
                    onChanged: (value) {
                      _clock.stop();
                      _clock.value = value;
                      setState(() {});
                    },
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final (at, label) in _study.phases)
                        ActionChip(
                          avatar: now >= at
                              ? Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: palette.accent,
                                )
                              : null,
                          label: Text('$label · $at ms'),
                          tooltip: 'Saltar para $label',
                          onPressed: () => _seek(at),
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: () => _play(restart: true),
                        icon: const Icon(Icons.replay, size: 18),
                        label: const Text('Repetir'),
                      ),
                      OutlinedButton(
                        onPressed: _clock.isAnimating ? _pause : _play,
                        child: Text(
                          _clock.isAnimating ? 'Pausar' : 'Reproduzir',
                        ),
                      ),
                      Text(
                        '$now / $total ms · ${_study.phaseAt(elapsed)}',
                        style: const TextStyle(
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          Wrap(
            spacing: 7,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final rate in [1.0, .5, .25])
                ChoiceChip(
                  label: Text(
                    rate == 1
                        ? '1×'
                        : rate == .5
                        ? '½×'
                        : '¼×',
                  ),
                  selected: _speed == rate,
                  onSelected: (_) {
                    final running = _clock.isAnimating;
                    _clock.stop();
                    setState(() => _speed = rate);
                    if (running) _play();
                  },
                ),
              FilterChip(
                label: const Text('Reflexo'),
                selected: _layers,
                onSelected: (value) => setState(() => _layers = value),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
