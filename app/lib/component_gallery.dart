import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'src/component_lab/motion_inspector.dart';
import 'src/components/component_motion.dart';
import 'src/components/controls.dart';
import 'src/components/surfaces.dart';
import 'src/scent_marks.dart';
import 'src/steel_theme.dart';

void main() => runApp(const ComponentGallery());

class ComponentGallery extends StatefulWidget {
  const ComponentGallery({super.key});

  @override
  State<ComponentGallery> createState() => _ComponentGalleryState();
}

class _ComponentGalleryState extends State<ComponentGallery> {
  // `?tema=dia` opens the bench in Day; Night is the default.
  bool _night = Uri.base.queryParameters['tema'] != 'dia';

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Scent Cue · Componentes',
    debugShowCheckedModeBanner: false,
    theme: (_night ? SteelPalette.night : SteelPalette.day).toTheme(),
    scrollBehavior: const MaterialScrollBehavior().copyWith(scrollbars: false),
    home: _Bench(
      night: _night,
      onTheme: (night) => setState(() => _night = night),
    ),
  );
}

class _Bench extends StatefulWidget {
  const _Bench({required this.night, required this.onTheme});

  final bool night;
  final ValueChanged<bool> onTheme;

  @override
  State<_Bench> createState() => _BenchState();
}

class _BenchState extends State<_Bench> {
  final _scroll = ScrollController();
  int _generation = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    final reset = await showScentCueDecision(
      context: context,
      title: 'Repor a bancada?',
      message:
          'As escolhas e os valores desta demonstração voltam ao início. '
          'A tua coleção não muda.',
      confirmLabel: 'Repor',
      destructive: true,
    );
    if (!reset || !mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _generation++);
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return Scaffold(
      body: Scrollbar(
        controller: _scroll,
        child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 740;
                  final width = wide
                      ? (constraints.maxWidth - 16) / 2
                      : constraints.maxWidth;
                  Widget cell(Widget child) =>
                      SizedBox(width: width, child: child);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        runSpacing: 12,
                        spacing: 24,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Bancada de componentes',
                            style: editorial(palette.ink, 36),
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox(
                                width: 300,
                                child: ScentCueSegments<bool>(
                                  options: const {false: 'Dia', true: 'Noite'},
                                  value: widget.night,
                                  onChanged: widget.onTheme,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _reset,
                                icon: const Icon(Icons.restart_alt, size: 18),
                                label: const Text('Repor bancada'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Os controlos da app, com dados de demonstração. '
                        'Nada aqui grava na tua coleção.',
                        style: TextStyle(color: palette.muted),
                      ),
                      const SizedBox(height: 12),
                      const MotionInspector(),
                      const SizedBox(height: 20),
                      KeyedSubtree(
                        key: ValueKey(_generation),
                        child: Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            cell(const _ActionsLab()),
                            cell(const _AnchoredLab()),
                            cell(const _FieldsLab()),
                            cell(const _ChoiceLab()),
                            cell(const _SliderScrollLab()),
                            cell(const _ProgressLab()),
                            cell(const _LoadingLab()),
                            cell(const _SurfacesLab()),
                            cell(const _IdentityMarksLab()),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionsLab extends StatefulWidget {
  const _ActionsLab();

  @override
  State<_ActionsLab> createState() => _ActionsLabState();
}

class _ActionsLabState extends State<_ActionsLab> {
  int _samples = 2;
  bool _pinned = false;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return _Sample('01', 'Botões e ícones', [
      const _Note(
        'Toca depressa: cada toque conta logo, e a pressão nunca atrasa '
        'o valor.',
      ),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: () => setState(() => _samples++),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Juntar amostra'),
          ),
          OutlinedButton(
            onPressed: _samples == 0 ? null : () => setState(() => _samples--),
            child: const Text('Retirar'),
          ),
          const TextButton(onPressed: null, child: Text('Indisponível')),
        ],
      ),
      Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: ScentCueBeat(
                motion: ScentCueMotion.tick,
                signal: _samples,
                edge: false,
                child: Text(
                  _samples == 1 ? '1 amostra' : '$_samples amostras',
                  style: TextStyle(
                    color: palette.ink,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: _pinned
                ? 'Desafixar da prateleira'
                : 'Fixar na prateleira',
            isSelected: _pinned,
            onPressed: () => setState(() => _pinned = !_pinned),
            icon: const Icon(Icons.push_pin_outlined, size: 20),
            selectedIcon: Icon(Icons.push_pin, size: 20, color: palette.accent),
          ),
          IconButton(
            tooltip: 'Partilhar (indisponível)',
            onPressed: null,
            icon: const Icon(Icons.ios_share, size: 20),
          ),
        ],
      ),
    ]);
  }
}

const _sortOptions = {
  'Sem ordenação': 'Sem ordenação',
  'Por marca': 'Por marca',
  'Por nome': 'Por nome',
  'Por intensidade': 'Por intensidade',
};

class _AnchoredLab extends StatefulWidget {
  const _AnchoredLab();

  @override
  State<_AnchoredLab> createState() => _AnchoredLabState();
}

class _AnchoredLabState extends State<_AnchoredLab> {
  String _sort = 'Sem ordenação';

  @override
  Widget build(BuildContext context) =>
      _Sample('02', 'Menus e caixas ancoradas', [
        const _Note(
          'Setas, Home e End percorrem as opções. Enter escolhe, Escape e Tab '
          'fecham e devolvem o foco ao botão.',
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ScentCueMenu<String>(
              tooltip: 'Ordenar perfumes',
              label: 'Ordenar',
              value: _sort,
              disabled: const {'Por intensidade'},
              options: _sortOptions,
              onSelected: (value) => setState(() => _sort = value),
            ),
            ScentCueMenu<String>(
              tooltip: 'Mais opções de ordem',
              value: _sort,
              disabled: const {'Por intensidade'},
              options: _sortOptions,
              onSelected: (value) => setState(() => _sort = value),
            ),
          ],
        ),
        Semantics(liveRegion: true, child: Text('Ordem atual · $_sort')),
        Align(
          alignment: Alignment.centerLeft,
          child: ScentCuePopover(
            title: 'Fonte da ficha',
            trigger: (context, open, toggle, focusNode) => TextButton.icon(
              focusNode: focusNode,
              onPressed: toggle,
              icon: const Icon(Icons.info_outline, size: 18),
              label: Text(open ? 'Fechar fonte' : 'Fonte da ficha'),
            ),
            child: const Text(
              'Dados de Scento (CC BY 4.0) e Openfume (ODbL 1.0). A coleção e '
              'os desejos ficam guardados neste dispositivo.',
            ),
          ),
        ),
      ]);
}

const _demoPerfumes = [
  ('Terre d’Hermès', 'Hermès · Vetiver, cedro'),
  ('Tam Dao', 'Diptyque · Sândalo, cedro'),
  ('Aventus', 'Creed · Ananás, bétula'),
  ('Encre Noire', 'Lalique · Vetiver, cipreste'),
];

class _FieldsLab extends StatefulWidget {
  const _FieldsLab();

  @override
  State<_FieldsLab> createState() => _FieldsLabState();
}

class _FieldsLabState extends State<_FieldsLab> {
  final _query = TextEditingController();
  final _name = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _enabled = true;
  String? _valid;

  @override
  void dispose() {
    _query.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final query = _query.text.trim().toLowerCase();
    final matches = [
      for (final item in _demoPerfumes)
        if ('${item.$1} ${item.$2}'.toLowerCase().contains(query)) item,
    ];
    return _Sample('03', 'Campos e pesquisa', [
      ScentCueSearchField(
        controller: _query,
        enabled: _enabled,
        onChanged: (_) => setState(() {}),
        label: 'Pesquisar perfumes',
        hint: 'Experimenta «cedro» ou «âmbar»',
      ),
      if (matches.isEmpty)
        ScentCueNotice(message: 'Não encontrámos «${_query.text.trim()}».')
      else
        for (final (name, detail) in matches)
          Text.rich(
            TextSpan(
              text: name,
              style: const TextStyle(fontWeight: FontWeight.w700),
              children: [
                TextSpan(
                  text: '  $detail',
                  style: TextStyle(
                    color: palette.muted,
                    fontWeight: FontWeight.w400,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
      const Divider(height: 8),
      Form(
        key: _form,
        child: TextFormField(
          controller: _name,
          enabled: _enabled,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _validate(),
          decoration: const InputDecoration(labelText: 'Nome do perfume'),
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Indica o nome do perfume.' : null,
        ),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TextButton(
            onPressed: _enabled ? _validate : null,
            child: const Text('Validar campo'),
          ),
          TextButton(
            onPressed: () => setState(() => _enabled = !_enabled),
            child: Text(_enabled ? 'Desativar campos' : 'Reativar campos'),
          ),
          if (_valid != null)
            Semantics(
              liveRegion: true,
              child: ScentCueBeat(
                motion: ScentCueMotion.reveal,
                signal: _valid,
                onMount: true,
                edge: false,
                child: Text('Válido · $_valid'),
              ),
            ),
        ],
      ),
    ]);
  }

  void _validate() {
    final ok = _form.currentState!.validate();
    setState(() => _valid = ok ? _name.text.trim() : null);
  }
}

class _ChoiceLab extends StatefulWidget {
  const _ChoiceLab();

  @override
  State<_ChoiceLab> createState() => _ChoiceLabState();
}

class _ChoiceLabState extends State<_ChoiceLab> {
  String _destination = 'Coleção', _segment = 'Nicho';
  bool _photo = false;

  @override
  Widget build(BuildContext context) =>
      _Sample('04', 'Select, interruptor e segmentos', [
        const _Note('Guardar em'),
        ScentCueSegments<String>(
          options: const {'Coleção': 'Coleção', 'Desejos': 'Desejos'},
          value: _destination,
          onChanged: (value) => setState(() => _destination = value),
        ),
        DropdownMenu<String>(
          requestFocusOnTap: false,
          expandedInsets: EdgeInsets.zero,
          label: const Text('Segmento'),
          initialSelection: _segment,
          onSelected: (value) => setState(() => _segment = value ?? _segment),
          dropdownMenuEntries: const [
            DropdownMenuEntry(value: 'Nicho', label: 'Nicho'),
            DropdownMenuEntry(value: 'Designer', label: 'Designer'),
            DropdownMenuEntry(value: 'Árabe', label: 'Árabe'),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Só com fotografia'),
          subtitle: Text(_photo ? 'Ligado' : 'Desligado'),
          value: _photo,
          onChanged: (value) => setState(() => _photo = value),
        ),
        Text(
          '$_destination · $_segment · ${_photo ? 'com fotografia' : 'todas'}',
        ),
      ]);
}

class _SliderScrollLab extends StatefulWidget {
  const _SliderScrollLab();

  @override
  State<_SliderScrollLab> createState() => _SliderScrollLabState();
}

class _SliderScrollLabState extends State<_SliderScrollLab> {
  final _scroll = ScrollController();
  double _volume = .45;

  static const _notes = [
    'Bergamota',
    'Pimenta rosa',
    'Toranja',
    'Vetiver',
    'Cedro',
    'Íris',
    'Olíbano',
    'Tabaco',
    'Âmbar',
    'Almíscar',
  ];

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  int get _ml => (5 + _volume * 195).round();

  @override
  Widget build(BuildContext context) => _Sample('05', 'Slider e scroll', [
    ScentCueSlider(
      label: 'Volume do frasco',
      value: _volume,
      format: (value) => '${(5 + value * 195).round()} ml',
      onChanged: (value) => setState(() => _volume = value),
    ),
    _Note('O valor segue o dedo; o número assenta ao largar ($_ml ml).'),
    const _Note('Arrasta a pega: comprime ao agarrar e a lista segue o gesto.'),
    SizedBox(
      height: 190,
      child: Scrollbar(
        thumbVisibility: true,
        interactive: true,
        controller: _scroll,
        child: ListView.separated(
          controller: _scroll,
          padding: const EdgeInsets.only(right: 15),
          itemCount: _notes.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (_, index) => ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
            leading: Text('${index + 1}'.padLeft(2, '0')),
            title: Text(_notes[index]),
          ),
        ),
      ),
    ),
  ]);
}

class _ProgressLab extends StatefulWidget {
  const _ProgressLab();

  @override
  State<_ProgressLab> createState() => _ProgressLabState();
}

class _ProgressLabState extends State<_ProgressLab> {
  int _total = 4, _done = 1;
  Timer? _timer;
  bool _waiting = false;
  String? _outcome;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _wait(Duration latency) {
    _timer?.cancel();
    setState(() {
      _waiting = true;
      _outcome = null;
    });
    _timer = Timer(latency, () {
      if (!mounted) return;
      setState(() {
        _waiting = false;
        _outcome = 'Resposta em ${latency.inMilliseconds} ms.';
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final status = _total == 0
        ? 'Sem amostras para rever'
        : _done == _total
        ? 'Revisão concluída · $_done de $_total'
        : 'Amostras revistas · $_done de $_total';
    return _Sample('06', 'Progresso e espera', [
      Semantics(liveRegion: true, child: Text(status)),
      if (_total > 0)
        ScentCueProgress(
          value: _done / _total,
          label: 'Progresso da revisão de exemplo',
        )
      else
        Text(
          'Sem tarefas, a barra não aparece.',
          style: TextStyle(color: palette.muted, fontSize: 12),
        ),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          OutlinedButton(
            onPressed: _total == 0 || _done == _total
                ? null
                : () => setState(() => _done++),
            child: const Text('Concluir amostra'),
          ),
          TextButton(
            onPressed: () => setState(() {
              _total = 4;
              _done = 0;
            }),
            child: const Text('Repor'),
          ),
          TextButton(
            onPressed: () => setState(() => _total = _done = 0),
            child: const Text('Sem amostras'),
          ),
        ],
      ),
      const Divider(height: 8),
      const _Note(
        'O indicador só aparece se a espera passar 120 ms e desaparece quando '
        'a resposta chega, sem terminar a volta.',
      ),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton(
            onPressed: _waiting
                ? null
                : () => _wait(const Duration(milliseconds: 900)),
            child: _waiting
                ? Semantics(
                    liveRegion: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        ScentCueWaitIndicator(color: palette.muted),
                        const Text('A aguardar…'),
                      ],
                    ),
                  )
                : const Text('Espera lenta'),
          ),
          TextButton(
            onPressed: _waiting
                ? null
                : () => _wait(const Duration(milliseconds: 80)),
            child: const Text('Espera rápida'),
          ),
          if (_outcome != null)
            Semantics(liveRegion: true, child: Text(_outcome!)),
        ],
      ),
    ]);
  }
}

enum _Outcome { ficha, vazio, falha }

class _LoadingLab extends StatefulWidget {
  const _LoadingLab();

  @override
  State<_LoadingLab> createState() => _LoadingLabState();
}

class _LoadingLabState extends State<_LoadingLab> {
  var _selection = _Outcome.ficha;
  _Outcome? _result;
  bool _skeleton = true, _slow = true, _pending = false;
  int _request = 0;
  Timer? _timer;

  /// Each request carries a number; an older answer never fills the slot.
  void _start({_Outcome? retry, bool refresh = false}) {
    final result = retry ?? _selection;
    final request = ++_request;
    _timer?.cancel();
    setState(() {
      _pending = true;
      if (!refresh) _result = null;
    });
    _timer = Timer(Duration(milliseconds: _slow ? 1200 : 80), () {
      if (!mounted || request != _request) return;
      setState(() {
        _pending = false;
        _result = result;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final result = _result;
    final refreshing = _pending && result != null;
    return _Sample('07', 'Do placeholder à ficha', [
      const _Note(
        'Mesma latência simulada para as duas esperas. Atualizar mantém a '
        'ficha anterior legível enquanto espera.',
      ),
      ScentCueSegments<bool>(
        options: const {true: 'Skeleton', false: 'Indicador'},
        value: _skeleton,
        onChanged: (value) => setState(() => _skeleton = value),
      ),
      ScentCueSegments<bool>(
        options: const {false: 'Rápida · 80 ms', true: 'Lenta · 1,2 s'},
        value: _slow,
        onChanged: (value) => setState(() => _slow = value),
      ),
      ScentCueSegments<_Outcome>(
        options: const {
          _Outcome.ficha: 'Ficha',
          _Outcome.vazio: 'Vazio',
          _Outcome.falha: 'Falha',
        },
        value: _selection,
        onChanged: (value) => setState(() => _selection = value),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          FilledButton(onPressed: _start, child: const Text('Abrir ficha')),
          OutlinedButton(
            onPressed: result == null ? null : () => _start(refresh: true),
            child: const Text('Atualizar'),
          ),
        ],
      ),
      if (refreshing)
        Row(
          spacing: 8,
          children: [
            const ScentCueWaitIndicator(size: 13),
            Text(
              'A atualizar…',
              style: TextStyle(color: palette.muted, fontSize: 12),
            ),
          ],
        ),
      if (result == null && !_pending)
        const _Note('Ainda sem pedido.')
      else if ((_pending && result == null) || result == _Outcome.ficha)
        ScentCueResultSlot(
          loading: _pending && result == null,
          skeleton: _skeleton,
          title: 'Terre d’Hermès',
          detail: 'Hermès · Vetiver, cedro',
        )
      else
        ScentCueNotice(
          message: result == _Outcome.falha
              ? 'Não foi possível ler a ficha.'
              : 'Não há perfumes nesta seleção.',
          error: result == _Outcome.falha,
          action: result == _Outcome.falha
              ? TextButton(
                  onPressed: _pending
                      ? null
                      : () => _start(retry: _Outcome.ficha),
                  child: const Text('Tentar novamente'),
                )
              : null,
        ),
    ]);
  }
}

class _SurfacesLab extends StatefulWidget {
  const _SurfacesLab();

  @override
  State<_SurfacesLab> createState() => _SurfacesLabState();
}

class _SurfacesLabState extends State<_SurfacesLab> {
  bool _tray = false, _fail = false, _saving = false, _failed = false;
  String _segment = 'Nicho';
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// The confirmation shows only after the simulated write has finished.
  void _save() {
    _timer?.cancel();
    setState(() {
      _saving = true;
      _failed = false;
    });
    _timer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failed = _fail;
      });
      if (!_fail) {
        showScentCueConfirmation(
          context,
          'Guardado na demonstração. A tua coleção não muda.',
        );
      }
    });
  }

  Future<void> _sheet() async {
    final choice = await showScentCueSheet<String>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 470),
      scrollControlled: false,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'Segmento',
                style: editorial(SteelPalette.of(context).ink, 28),
              ),
            ),
            for (final option in const ['Nicho', 'Designer', 'Árabe'])
              ListTile(
                title: Text(option),
                selected: option == _segment,
                trailing: option == _segment ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, option),
              ),
          ],
        ),
      ),
    );
    if (choice != null && mounted) setState(() => _segment = choice);
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return _Sample('08', 'Modais, barras e avisos', [
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          OutlinedButton(
            onPressed: () => showScentCueDialog<void>(
              context: context,
              builder: (dialog) => AlertDialog(
                title: const Text('Notas olfativas'),
                content: const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ScentCueTag('Bergamota'),
                    ScentCueTag('Cedro'),
                    ScentCueTag('Almíscar'),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialog),
                    child: const Text('Fechar'),
                  ),
                ],
              ),
            ),
            child: const Text('Modal · notas'),
          ),
          OutlinedButton(onPressed: _sheet, child: Text('Folha · $_segment')),
          TextButton(
            onPressed: () => setState(() => _tray = !_tray),
            child: Text(_tray ? 'Fechar barra' : 'Barra não modal'),
          ),
        ],
      ),
      ScentCueBar(
        visible: _tray,
        message: 'Três perfumes escolhidos. O resto continua ativo.',
        action: TextButton(
          onPressed: () => setState(() => _tray = false),
          child: const Text('Fechar'),
        ),
      ),
      const Divider(height: 8),
      const _Note('Gravação simulada: a confirmação só aparece depois.'),
      ScentCueSegments<bool>(
        options: const {false: 'Grava', true: 'Falha'},
        value: _fail,
        onChanged: _saving ? null : (value) => setState(() => _fail = value),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? Semantics(
                  liveRegion: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      ScentCueWaitIndicator(color: palette.muted),
                      const Text('A guardar…'),
                    ],
                  ),
                )
              : const Text('Guardar perfume'),
        ),
      ),
      if (_failed)
        ScentCueNotice(
          message: 'Não foi possível guardar. Nada mudou.',
          error: true,
          action: TextButton(
            onPressed: () {
              setState(() => _fail = false);
              _save();
            },
            child: const Text('Tentar novamente'),
          ),
        ),
    ]);
  }
}

class _IdentityMarksLab extends StatelessWidget {
  const _IdentityMarksLab();

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return _Sample('09', 'Segmentos, famílias e tiers', [
      const _Note(
        'Forma, cor e nome nos segmentos e nas famílias; escala de tinta nos '
        'tiers, sem usar o acento.',
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final segment in ScentSegment.values)
            ScentSegmentTag(segment.label, segment: segment),
          const ScentSegmentTag('Casa histórica'),
          const ScentSegmentTag('Artesanal'),
        ],
      ),
      const Divider(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final family in ScentFamily.values) ScentFamilyChip(family),
        ],
      ),
      const Divider(height: 8),
      Column(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final tier in ScentTier.values)
            Row(
              spacing: 12,
              children: [
                ScentTierBadge(
                  tier,
                  width: 48,
                  height: 40,
                  radius: 12,
                  fontSize: 20,
                ),
                Expanded(
                  child: Text(
                    tier.description,
                    style: TextStyle(color: palette.muted, fontSize: 13),
                  ),
                ),
              ],
            ),
        ],
      ),
    ]);
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(color: SteelPalette.of(context).muted, fontSize: 13),
  );
}

class _Sample extends StatelessWidget {
  const _Sample(this.number, this.title, this.children);
  final String number, title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return ScentCuePanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        spacing: 12,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(number, style: indexLabel(palette.accent)),
          Text(title, style: editorial(palette.ink, 26)),
          ...children,
        ],
      ),
    );
  }
}
