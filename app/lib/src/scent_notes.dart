import 'locale.dart';
import 'note_names.dart';

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'fragrance.dart';
import 'note_index.dart';
import 'scent_marks.dart';
import 'steel_theme.dart';

typedef _Note = ({String label, ScentFamily? family});

/// The Portuguese name the app shows for a catalogue note.
String noteLabel(String note) =>
    noteIndex[note.trim().toLowerCase()]?.label ?? note.trim();

const _notes = <String, _Note>{
  'limão': (label: 'CÍTRICO', family: ScentFamily.citrico),
  'abacaxi': (label: 'FRUTADO', family: ScentFamily.floral),
  'bétula': (label: 'AMADEIRADO', family: ScentFamily.amadeirado),
  'almíscar': (label: 'ALMISCARADO', family: ScentFamily.ambar),
  'bergamota': (label: 'CÍTRICO', family: ScentFamily.citrico),
  'toranja': (label: 'CÍTRICO', family: ScentFamily.citrico),
  'cedro': (label: 'AMADEIRADO', family: ScentFamily.amadeirado),
  'sílex': (label: 'MINERAL', family: ScentFamily.aquatico),
  'patchouli': (label: 'TERROSO', family: ScentFamily.chipre),
};

typedef _Tier = ({String? title, String? hint, List<String> cards});

const _fallback = (label: '', family: null);
const _fallbackGlow = Color(0xffb5c8cb);

class ScentNotes extends StatefulWidget {
  const ScentNotes({
    super.key,
    required this.notes,
    this.pyramid,
    this.inspectMotion = false,
  });
  final List<String> notes;

  /// When the source separates the phases, each one gets its own row.
  final NotePyramid? pyramid;
  final bool inspectMotion;

  @override
  State<ScentNotes> createState() => _ScentNotesState();
}

class _ScentNotesState extends State<ScentNotes>
    with SingleTickerProviderStateMixin {
  static const _rowTime = 1700;

  /// The second card of a row starts 280 ms after the first.
  static const _stagger = 280 / _rowTime;
  final _cardKeys = <GlobalKey>[];

  GlobalKey _keyFor(int index) {
    while (_cardKeys.length <= index) {
      _cardKeys.add(GlobalKey());
    }
    return _cardKeys[index];
  }

  late final _clock = AnimationController(
    vsync: this,
    duration: _duration,
    animationBehavior: AnimationBehavior.preserve,
  );
  ScrollPosition? _scroll;
  Animation<double>? _route;
  int _columns = 2;
  bool _queued = false, _inspectorStarted = false, _slow = false;

  bool get _phased => !(widget.pyramid?.isEmpty ?? true);

  List<_Tier> get _tiers {
    final pyramid = widget.pyramid;
    if (pyramid == null || pyramid.isEmpty) {
      return [(title: null, hint: null, cards: widget.notes)];
    }
    return [
      for (final (title, hint, notes) in [
        ('SAÍDA', 'A primeira impressão', pyramid.top),
        ('CORAÇÃO', 'O corpo do perfume', pyramid.heart),
        ('FUNDO', 'O que fica na pele', pyramid.base),
      ])
        if (notes.isNotEmpty) (title: title, hint: hint, cards: notes),
    ];
  }

  /// Index of the first card on each row, across every phase.
  List<int> get _rowStarts {
    final starts = <int>[];
    var card = 0;
    for (final tier in _tiers) {
      for (var i = 0; i < tier.cards.length; i += _columns) {
        starts.add(card + i);
      }
      card += tier.cards.length;
    }
    return starts;
  }

  int get _cardCount => _tiers.fold(0, (sum, tier) => sum + tier.cards.length);
  int get _rowCount => math.max(1, _rowStarts.length);
  Duration get _duration => Duration(milliseconds: _rowTime * _rowCount);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scroll = Scrollable.maybeOf(context)?.position;
    if (_scroll != scroll) {
      _scroll?.removeListener(_queueReveal);
      _scroll = scroll?..addListener(_queueReveal);
    }
    final route = ModalRoute.of(context)?.animation;
    if (_route != route) {
      _route?.removeStatusListener(_onRouteStatus);
      _route = route?..addStatusListener(_onRouteStatus);
    }
    _queueReveal();
  }

  void _onRouteStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _queueReveal();
  }

  void _queueReveal() {
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (mounted) _revealVisibleRow();
    });
  }

  void _revealVisibleRow() {
    if (_cardCount == 0) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.value = 1;
      return;
    }
    if (_clock.isAnimating || _clock.value == 1) return;
    if (_route?.status == AnimationStatus.forward ||
        _route?.status == AnimationStatus.reverse) {
      return;
    }
    if (widget.inspectMotion && _inspectorStarted) return;

    final rows = _rowCount;
    final row = math.min(rows - 1, (_clock.value * rows + .00001).floor());
    final end = (row + 1) / rows;
    final scroll = _scroll;
    if (scroll != null && scroll.hasContentDimensions) {
      final card = _keyFor(_rowStarts[row]).currentContext?.findRenderObject();
      if (card is! RenderBox || !card.attached || !card.hasSize) return;
      final viewport = RenderAbstractViewport.maybeOf(card);
      if (viewport == null) return;
      final top = viewport.getOffsetToReveal(card, 0).offset;
      if (!widget.inspectMotion && top + card.size.height <= scroll.pixels) {
        _clock.value = end;
        _queueReveal();
        return;
      }
      final requiredInside = math.min(
        card.size.height * .64,
        scroll.viewportDimension * .52,
      );
      if (top + requiredInside > scroll.pixels + scroll.viewportDimension) {
        return;
      }
    }

    if (widget.inspectMotion) {
      _inspectorStarted = true;
      _clock.forward();
    } else {
      final remaining = Duration(
        milliseconds: math.max(
          1,
          ((end - _clock.value) * _duration.inMilliseconds).round(),
        ),
      );
      _clock.animateTo(end, duration: remaining).then((_) => _queueReveal());
    }
  }

  @override
  void didUpdateWidget(covariant ScentNotes oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = _slow ? _duration * 3 : _duration;
    if (_clock.duration != target) {
      _clock.duration = target;
      _queueReveal();
    }
  }

  @override
  void dispose() {
    _scroll?.removeListener(_queueReveal);
    _route?.removeStatusListener(_onRouteStatus);
    _clock.dispose();
    super.dispose();
  }

  void _toggleRate() {
    final wasPlaying = _clock.isAnimating;
    setState(() {
      _slow = !_slow;
      _clock.duration = _slow ? _duration * 3 : _duration;
      if (wasPlaying) _clock.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final notes = widget.notes;
    final phased = _phased;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.t('PERFIL OLFATIVO', 'SCENT PROFILE'),
          style: indexLabel(palette.accent),
        ),
        const SizedBox(height: 7),
        Text(
          phased
              ? context.t('Pirâmide olfativa', 'Fragrance pyramid')
              : context.t('Notas em destaque', 'Featured notes'),
          style: editorial(palette.ink, 29),
        ),
        const SizedBox(height: 12),
        if (notes.isEmpty && !phased)
          Text(
            context.t(
              'Ainda não há notas nesta ficha.',
              'Notes are not available yet.',
            ),
            style: TextStyle(color: palette.muted),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final cols =
                  w < 260 || MediaQuery.textScalerOf(context).scale(20) > 31
                  ? 1
                  : 2;
              if (_columns != cols) {
                _columns = cols;
                _clock.duration = _slow ? _duration * 3 : _duration;
                _queueReveal();
              }
              final width = (w - (cols - 1) * 9) / cols;
              final height = (width * .71).clamp(109.0, 149.0);
              final tiers = _tiers;
              final rows = _rowCount;
              var card = 0, rowBase = 0;
              final children = <Widget>[];
              for (final tier in tiers) {
                if (children.isNotEmpty) {
                  children.add(SizedBox(height: tier.title == null ? 9 : 18));
                }
                if (tier.title case final title?) {
                  children.add(
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.end,
                        children: [
                          Text(
                            context.t(
                              title,
                              {
                                    'SAÍDA': 'TOP',
                                    'CORAÇÃO': 'HEART',
                                    'FUNDO': 'BASE',
                                  }[title] ??
                                  title,
                            ),
                            style: indexLabel(palette.accent),
                          ),
                          Text(
                            context.t(
                              tier.hint!,
                              {
                                    'SAÍDA': 'First impression',
                                    'CORAÇÃO': 'The heart of the scent',
                                    'FUNDO': 'What stays on skin',
                                  }[title] ??
                                  tier.hint!,
                            ),
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                children.add(
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: [
                      for (var k = 0; k < tier.cards.length; k++)
                        SizedBox(
                          key: _keyFor(card + k),
                          width: width,
                          height: height,
                          child: _NoteCard(
                            key: ValueKey('scent-note-${card + k}'),
                            text: tier.cards[k],
                            number: card + k + 1,
                            showNumber: !phased,
                            delay:
                                (rowBase + k ~/ cols + (k % cols) * _stagger) /
                                rows,
                            span: (1 - (cols - 1) * _stagger) / rows,
                            clock: _clock,
                          ),
                        ),
                    ],
                  ),
                );
                card += tier.cards.length;
                rowBase += (tier.cards.length + cols - 1) ~/ cols;
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              );
            },
          ),
        if (!phased && notes.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            context.t(
              'A fonte não separa saída, coração e fundo.',
              'The source does not separate top, heart and base notes.',
            ),
            style: TextStyle(color: palette.muted, fontSize: 12),
          ),
        ],
        if (widget.inspectMotion && notes.isNotEmpty)
          AnimatedBuilder(
            animation: _clock,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ESTUDO DE MOVIMENTO',
                      style: indexLabel(palette.accent),
                    ),
                    Text(
                      '${(_clock.value * _duration.inMilliseconds).round()} ms',
                      style: TextStyle(color: palette.muted, fontSize: 11),
                    ),
                  ],
                ),
                Slider(
                  key: const ValueKey('note-motion-timeline'),
                  value: _clock.value,
                  label:
                      '${(_clock.value * _duration.inMilliseconds).round()} ms',
                  onChanged: (value) => setState(() {
                    _inspectorStarted = true;
                    _clock.value = value;
                  }),
                ),
                Wrap(
                  children: [
                    TextButton(
                      onPressed: () => setState(() {
                        _inspectorStarted = true;
                        if (_clock.isAnimating) {
                          _clock.stop();
                        } else {
                          _clock.forward(from: _clock.isCompleted ? 0 : null);
                        }
                      }),
                      child: Text(_clock.isAnimating ? 'Pausa' : 'Reproduzir'),
                    ),
                    TextButton(
                      onPressed: () {
                        _inspectorStarted = true;
                        _clock.forward(from: 0);
                      },
                      child: const Text('Repetir'),
                    ),
                    TextButton(
                      onPressed: _toggleRate,
                      child: Text(_slow ? '1/3×' : '1×'),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    super.key,
    required this.text,
    required this.number,
    this.showNumber = true,
    required this.delay,
    required this.span,
    required this.clock,
  });
  final String text;
  final int number;
  final bool showNumber;
  final double delay, span;
  final Animation<double> clock;

  @override
  Widget build(BuildContext context) {
    final note = noteIndex[text.trim().toLowerCase()];
    final label = note?.label ?? text.trim();
    final spec = _notes[label.toLowerCase()] ?? _fallback;
    final family = spec.family ?? ScentFamily.resolve(spec.label);
    final glow = family?.color(SteelPalette.night) ?? _fallbackGlow;
    final poster = note != null
        ? Image.asset(
            note.image,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            excludeFromSemantics: true,
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(.45, -.35),
                radius: 1,
                colors: [
                  glow.withValues(alpha: .64),
                  const Color(0xff253138),
                  const Color(0xff1a2228),
                ],
              ),
            ),
            child: Align(
              alignment: const Alignment(.77, -.53),
              child: family != null
                  ? ScentFamilyGlyph(
                      family,
                      size: 34,
                      color: glow.withValues(alpha: .78),
                    )
                  : Icon(
                      Icons.blur_on,
                      size: 37,
                      color: glow.withValues(alpha: .78),
                    ),
            ),
          );
    return AnimatedBuilder(
      animation: clock,
      child: poster,
      builder: (context, artwork) {
        final t = ((clock.value - delay) / span).clamp(0.0, 1.0);
        // A long rise that keeps decelerating, then a slight float before
        // the card rests: no overshoot, no hold before it starts.
        final lift = Curves.easeOutQuart.transform(t);
        final settle = math.sin(math.pi * ((t - .5) / .5).clamp(0.0, 1.0));
        final entry = Curves.easeOutCubic.transform((t / .5).clamp(0.0, 1.0));
        final image = Curves.easeOutCubic.transform(
          ((t - .05) / .75).clamp(0.0, 1.0),
        );
        final flare = ((t - .3) / .65).clamp(0.0, 1.0);
        return Transform.translate(
          offset: Offset(
            (number.isOdd ? -1 : 1) * 7 * (1 - lift),
            26 * (1 - lift) - 1.8 * settle,
          ),
          transformHitTests: false,
          child: Transform.scale(
            scale: .95 + .05 * lift,
            transformHitTests: false,
            child: Opacity(
              opacity: .31 + .69 * entry,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: Color(0xff273037)),
                    Opacity(
                      key: ValueKey('note-image-$number'),
                      opacity: .14 + .86 * image,
                      child: Transform.scale(
                        scale: 1.13 - .13 * image,
                        alignment: Alignment.bottomCenter,
                        child: artwork,
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x390e1215),
                            Color(0x000e1215),
                            Color(0xe5101518),
                          ],
                          stops: [0, .35, 1],
                        ),
                      ),
                    ),
                    if (showNumber)
                      Positioned(
                        top: 8,
                        left: 9,
                        child: ExcludeSemantics(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xc5202525),
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(
                                color: const Color(0x60fff6db),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 3,
                              ),
                              child: Text(
                                number.toString().padLeft(2, '0'),
                                style: indexLabel(const Color(0xfffbf4e3))
                                    .copyWith(fontSize: 8, letterSpacing: 1),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 10,
                      left: 11,
                      right: 9,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (spec.label.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 5,
                              children: [
                                if (family != null)
                                  ScentFamilyGlyph(
                                    family,
                                    size: 11,
                                    color: glow,
                                  ),
                                Flexible(
                                  child: Text(
                                    context.t(
                                      spec.label,
                                      {
                                            'CÍTRICO': 'CITRUS',
                                            'AMADEIRADO': 'WOODY',
                                            'FRUTADO': 'FRUITY',
                                            'ALMISCARADO': 'MUSKY',
                                            'TERROSO': 'EARTHY',
                                          }[spec.label] ??
                                          spec.label,
                                    ),
                                    style: indexLabel(glow).copyWith(
                                      fontSize: 8,
                                      letterSpacing: 1.25,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          Text(
                            noteName(label, context.english),
                            style: editorial(Colors.white, 23),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (flare > 0 && flare < 1)
                      IgnorePointer(
                        child: CustomPaint(painter: _ScentGleam(flare, glow)),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ScentGleam extends CustomPainter {
  const _ScentGleam(this.travel, this.color);
  final double travel;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width * (-.34 + 1.53 * travel);
    final strength = math.sin(math.pi * travel);
    final stripe = Rect.fromLTWH(x - 35, 0, 70, size.height);
    canvas.save();
    canvas.transform(
      Float64List.fromList([1, 0, 0, 0, -.26, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
    );
    canvas.drawRect(
      stripe,
      Paint()
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0),
            color.withValues(alpha: .26 * strength),
            color.withValues(alpha: 0),
          ],
        ).createShader(stripe),
    );
    canvas.restore();

    final glint = math.pow(strength, 2).toDouble();
    final point = Offset(
      size.width * .82 + 12 * travel,
      size.height * .22 - 10 * travel,
    );
    final radius = 3 + 4 * strength;
    final sparkle = Path()
      ..moveTo(point.dx - radius, point.dy)
      ..quadraticBezierTo(
        point.dx,
        point.dy - 1,
        point.dx,
        point.dy - radius * 1.3,
      )
      ..quadraticBezierTo(point.dx + 1, point.dy, point.dx + radius, point.dy)
      ..quadraticBezierTo(
        point.dx,
        point.dy + 1,
        point.dx,
        point.dy + radius * 1.3,
      )
      ..quadraticBezierTo(point.dx - 1, point.dy, point.dx - radius, point.dy);
    canvas.drawPath(
      sparkle,
      Paint()..color = color.withValues(alpha: .5 * glint),
    );
  }

  @override
  bool shouldRepaint(_ScentGleam old) =>
      travel != old.travel || color != old.color;
}
