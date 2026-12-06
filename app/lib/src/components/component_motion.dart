import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// One named beat of a component gesture, as a fraction of its duration.
typedef CuePhase = (double at, String label);

/// The shared vocabulary of component motion.
///
/// Frequent gestures answer at once and settle quickly. Rarer, weightier
/// events get a little anticipation and a longer settle. Nothing here shakes
/// sideways, emits particles or makes sound.
enum ScentCueMotion {
  contact('Pressão', 170, [(0, 'Contacto'), (.38, 'Resposta'), (1, 'Repouso')]),
  choice('Seleção', 190, [
    (0, 'Contacto'),
    (.28, 'Resposta'),
    (.68, 'Assentamento'),
    (1, 'Repouso'),
  ]),
  reveal('Aparecer', 150, [
    (0, 'Resposta'),
    (.6, 'Assentamento'),
    (1, 'Repouso'),
  ]),
  tick('Valor', 105, [(0, 'Resposta'), (1, 'Repouso')]),
  menu('Menu', 170, [(0, 'Resposta'), (.67, 'Assentamento'), (1, 'Repouso')]),
  arrive('Chegada', 160, [(0, 'Resposta'), (1, 'Repouso')]),
  notice('Aviso', 260, [(0, 'Resposta'), (.7, 'Assentamento'), (1, 'Repouso')]),
  panel('Superfície', 230, [
    (0, 'Resposta'),
    (.76, 'Assentamento'),
    (1, 'Repouso'),
  ]),
  decision('Decisão', 300, [
    (0, 'Antecipação'),
    (.16, 'Resposta'),
    (.7, 'Assentamento'),
    (1, 'Repouso'),
  ]),
  alert('Falha', 340, [
    (0, 'Antecipação'),
    (.24, 'Contacto'),
    (.5, 'Resposta'),
    (.76, 'Assentamento'),
    (1, 'Repouso'),
  ]),
  confirmation('Confirmação', 460, [
    (0, 'Antecipação'),
    (.16, 'Contacto'),
    (.44, 'Resposta'),
    (.7, 'Assentamento'),
    (1, 'Repouso'),
  ]),
  complete('Conclusão', 520, [
    (0, 'Contacto'),
    (.2, 'Resposta'),
    (.8, 'Assentamento'),
    (1, 'Repouso'),
  ]);

  const ScentCueMotion(this.label, this.milliseconds, this.phases);
  final String label;
  final int milliseconds;
  final List<CuePhase> phases;
  Duration get duration => Duration(milliseconds: milliseconds);

  CueFrame sample(double time) {
    final t = time.clamp(0.0, 1.0);
    return switch (this) {
      contact => CueFrame.press(
        t < .382
            ? Curves.easeOutCubic.transform(t / .382)
            : 1 - Curves.easeOutCubic.transform((t - .382) / .618),
      ),
      choice => CueFrame(
        dx: cueTrack(t, const [(0, -6), (.68, 1.1), (1, 0)]),
        gleam: cueTrack(t, const [(0, 0), (.28, .65), (1, 0)]),
      ),
      reveal => CueFrame(
        scale: cueTrack(t, const [(0, .72), (.6, 1.06), (1, 1)]),
        opacity: cueTrack(t, const [(0, 0), (.45, 1), (1, 1)]),
      ),
      tick => CueFrame(
        dy: cueTrack(t, const [(0, -1.5), (1, 0)]),
        scale: cueTrack(t, const [(0, 1.04), (1, 1)]),
      ),
      menu => CueFrame(
        dy: cueTrack(t, const [(0, -5), (.67, 1), (1, 0)]),
        scale: cueTrack(t, const [(0, .98), (.67, 1), (1, 1)]),
        opacity: cueTrack(t, const [(0, 0), (.67, 1), (1, 1)]),
      ),
      arrive => CueFrame(
        dy: cueTrack(t, const [(0, 3), (1, 0)]),
        opacity: cueTrack(t, const [(0, 0), (.55, 1), (1, 1)]),
      ),
      notice => CueFrame(
        dy: cueTrack(t, const [(0, 10), (.7, -1.2), (1, 0)]),
        opacity: cueTrack(t, const [(0, 0), (.4, 1), (1, 1)]),
        gleam: cueTrack(t, const [(0, 0), (.42, .4), (1, 0)]),
      ),
      panel => CueFrame(
        dy: cueTrack(t, const [(0, 9), (.76, -1), (1, 0)]),
        scale: cueTrack(t, const [(0, .974), (.76, 1.005), (1, 1)]),
        gleam: cueTrack(t, const [(0, 0), (.36, .44), (1, 0)]),
      ),
      decision => CueFrame(
        dy: cueTrack(t, const [(0, 14), (.16, 12), (.7, -1.5), (1, 0)]),
        scale: cueTrack(t, const [(0, .955), (.16, .962), (.7, 1.008), (1, 1)]),
        gleam: cueTrack(t, const [(0, 0), (.5, .7), (1, 0)]),
      ),
      alert => CueFrame(
        dy: cueTrack(t, const [(0, 0), (.24, 1.5), (.5, -1), (.76, 0)]),
        scale: cueTrack(t, const [
          (0, 1),
          (.24, .84),
          (.5, 1.12),
          (.76, .98),
          (1, 1),
        ]),
      ),
      confirmation => CueFrame(
        dy: cueTrack(t, const [(0, 3), (.44, -2.5), (.7, .45), (1, 0)]),
        scale: cueTrack(t, const [(0, .93), (.44, 1.045), (.7, .992), (1, 1)]),
        gleam: cueTrack(t, const [(0, 0), (.32, .95), (1, 0)]),
      ),
      complete => CueFrame(
        gleam: cueTrack(t, const [(0, 0), (.2, .85), (.8, .3), (1, 0)]),
        sweep: Curves.easeInOutCubic.transform(t),
      ),
    };
  }

  String phaseAt(double time) {
    var label = phases.first.$2;
    for (final (at, name) in phases) {
      if (time >= at) label = name;
    }
    return label;
  }
}

/// Piecewise easeOutCubic between keyframes `(time, value)`.
double cueTrack(double t, List<(double, double)> points) {
  if (t <= points.first.$1) return points.first.$2;
  for (var i = 1; i < points.length; i++) {
    final (start, from) = points[i - 1];
    final (end, to) = points[i];
    if (t <= end) {
      final p = Curves.easeOutCubic.transform((t - start) / (end - start));
      return from + (to - from) * p;
    }
  }
  return points.last.$2;
}

/// Where an element goes when it leaves. Exits are quick and quiet.
enum CueExit {
  menu(110, CueFrame(dy: -3, scale: .99, opacity: 0)),
  surface(125, CueFrame(dy: 4, opacity: 0)),
  reveal(90, CueFrame(scale: .8, opacity: 0));

  const CueExit(this.milliseconds, this.to);
  final int milliseconds;
  final CueFrame to;
  Duration get duration => Duration(milliseconds: milliseconds);

  CueFrame sample(double time, {CueFrame from = const CueFrame.rest()}) =>
      CueFrame.lerp(
        from,
        to,
        Curves.easeInCubic.transform(time.clamp(0.0, 1.0)),
      );
}

class CueFrame {
  const CueFrame({
    this.dx = 0,
    this.dy = 0,
    this.scale = 1,
    this.opacity = 1,
    this.gleam = 0,
    this.sweep = 0,
  });
  const CueFrame.rest() : this();

  factory CueFrame.press(
    double amount, {
    double depth = 2,
    double give = .045,
  }) => CueFrame(
    dy: depth * amount,
    scale: 1 - give * amount,
    gleam: .42 * amount,
  );

  static CueFrame lerp(CueFrame a, CueFrame b, double t) => CueFrame(
    dx: a.dx + (b.dx - a.dx) * t,
    dy: a.dy + (b.dy - a.dy) * t,
    scale: a.scale + (b.scale - a.scale) * t,
    opacity: a.opacity + (b.opacity - a.opacity) * t,
    gleam: a.gleam + (b.gleam - a.gleam) * t,
    sweep: a.sweep + (b.sweep - a.sweep) * t,
  );

  final double dx, dy, scale, opacity, gleam, sweep;

  bool get resting =>
      dx.abs() < .001 &&
      dy.abs() < .001 &&
      (scale - 1).abs() < .001 &&
      opacity > .999 &&
      gleam < .001;
}

/// Puts components on an inspected timeline instead of their own clocks.
///
/// The bench wraps real components in this widget to pause, slow down, seek
/// and replay them. Without it, every component runs on its own controller.
class ScentCueScrub extends InheritedWidget {
  const ScentCueScrub({
    super.key,
    required this.elapsed,
    this.layers = true,
    this.pressed = false,
    required super.child,
  });

  final Duration elapsed;

  /// Whether buttons on the stage play the press. Other studies keep them
  /// at rest so a dialog's actions do not dip with the dialog.
  final bool pressed;

  /// Whether light layers (edge gleam, sheen) are drawn.
  final bool layers;

  static ScentCueScrub? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ScentCueScrub>();

  /// Progress of a beat that starts at [delay], or null when not scrubbed.
  static double? progressOf(
    BuildContext context,
    Duration duration, {
    Duration delay = Duration.zero,
  }) {
    final scrub = maybeOf(context);
    if (scrub == null) return null;
    return ((scrub.elapsed - delay).inMicroseconds / duration.inMicroseconds)
        .clamp(0.0, 1.0);
  }

  @override
  bool updateShouldNotify(ScentCueScrub old) =>
      old.elapsed != elapsed || old.layers != layers || old.pressed != pressed;
}

class CueVisual extends StatelessWidget {
  const CueVisual({
    super.key,
    required this.frame,
    required this.child,
    this.edge = false,
    this.tint,
  });

  final CueFrame frame;
  final Widget child;
  final bool edge;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final layers = ScentCueScrub.maybeOf(context)?.layers ?? true;
    Widget content = edge && layers && frame.gleam > .001
        ? CustomPaint(
            foregroundPainter: _CueEdge(
              tint ?? Theme.of(context).colorScheme.primary,
              frame.gleam,
            ),
            child: child,
          )
        : child;
    if (frame.opacity < .999) {
      content = Opacity(opacity: frame.opacity.clamp(0.0, 1.0), child: content);
    }
    return Transform.translate(
      offset: Offset(frame.dx, frame.dy),
      transformHitTests: false,
      child: Transform.scale(
        scale: frame.scale,
        transformHitTests: false,
        child: content,
      ),
    );
  }
}

class _CueEdge extends CustomPainter {
  const _CueEdge(this.accent, this.energy);
  final Color accent;
  final double energy;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 24 || size.height < 6) return;
    final edge = Rect.fromLTWH(12, size.height - 2, size.width - 24, 1.5);
    final clear = accent.withValues(alpha: 0);
    final tint = accent.withValues(alpha: math.min(.9, energy));
    final paint = Paint()
      ..shader = LinearGradient(colors: [clear, tint, clear])
          .createShader(edge);
    canvas.drawRRect(
      RRect.fromRectAndRadius(edge, const Radius.circular(1)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_CueEdge old) =>
      old.accent != accent || old.energy != energy;
}

typedef CueBuilder = Widget Function(
  BuildContext context,
  double t,
  Widget child,
);

/// Plays one beat when mounted or when [signal] changes.
///
/// A beat never gates the content: the child is in place, focusable and
/// readable from the first frame. Under [ScentCueScrub] the beat follows the
/// inspected time, so seeking back reproduces the same frame.
class ScentCueBeat extends StatefulWidget {
  const ScentCueBeat({
    super.key,
    required this.motion,
    required this.child,
    this.signal,
    this.onMount = false,
    this.edge = true,
    this.tint,
    this.delay = Duration.zero,
    this.builder,
  });

  final ScentCueMotion motion;
  final Widget child;
  final Object? signal;
  final bool onMount, edge;
  final Color? tint;
  final Duration delay;

  /// Replaces [CueVisual] when a component draws its own layers from `t`.
  final CueBuilder? builder;

  @override
  State<ScentCueBeat> createState() => _ScentCueBeatState();
}

class _ScentCueBeatState extends State<ScentCueBeat>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: _total,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );

  Duration get _total => widget.delay + widget.motion.duration;

  double _local(double value) {
    final total = _total.inMicroseconds;
    final elapsed = value * total - widget.delay.inMicroseconds;
    return (elapsed / widget.motion.duration.inMicroseconds).clamp(0.0, 1.0);
  }

  @override
  void initState() {
    super.initState();
    if (widget.onMount) _clock.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant ScentCueBeat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.motion != oldWidget.motion || widget.delay != oldWidget.delay) {
      _clock.duration = _total;
    }
    if (widget.signal != null && widget.signal != oldWidget.signal) {
      _clock.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  Widget _paint(BuildContext context, double t, Widget child) =>
      widget.builder?.call(context, t, child) ??
      CueVisual(
        frame: widget.motion.sample(t),
        edge: widget.edge,
        tint: widget.tint,
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final scrubbed = ScentCueScrub.progressOf(
      context,
      widget.motion.duration,
      delay: widget.delay,
    );
    if (scrubbed != null) {
      final idle = widget.signal == null && !widget.onMount;
      return _paint(context, idle ? 1 : scrubbed, widget.child);
    }
    return AnimatedBuilder(
      animation: _clock,
      child: widget.child,
      builder: (context, child) =>
          _paint(context, _local(_clock.value), child!),
    );
  }
}

/// Keeps a child mounted while it leaves, so entry and exit both read.
///
/// Interrupting an entry or an exit continues from the visible pose instead
/// of jumping back to the start.
class ScentCuePresence extends StatefulWidget {
  const ScentCuePresence({
    super.key,
    required this.visible,
    required this.child,
    this.enter = ScentCueMotion.notice,
    this.exit = CueExit.surface,
    this.edge = false,
  });

  final bool visible;
  final Widget child;
  final ScentCueMotion enter;
  final CueExit exit;
  final bool edge;

  @override
  State<ScentCuePresence> createState() => _ScentCuePresenceState();
}

class _ScentCuePresenceState extends State<ScentCuePresence>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  late bool _mounted = widget.visible;
  bool _leaving = false;
  CueFrame? _from;

  CueFrame get _frame {
    final t = _clock.value;
    if (_leaving) {
      return widget.exit.sample(t, from: _from ?? const CueFrame.rest());
    }
    final target = widget.enter.sample(t);
    final from = _from;
    if (from == null) return target;
    return CueFrame.lerp(
      from,
      target,
      Curves.easeOutCubic.transform(math.min(1, t / .5)),
    );
  }

  @override
  void didUpdateWidget(covariant ScentCuePresence oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible == oldWidget.visible) return;
    final interrupted = _clock.isAnimating;
    final pose = _mounted ? _frame : null;
    if (widget.visible) {
      _from = interrupted ? pose : null;
      _leaving = false;
      _mounted = true;
      _clock.duration = widget.enter.duration;
      _clock.forward(from: 0);
    } else if (_mounted) {
      _from = pose;
      _leaving = true;
      _clock.duration = widget.exit.duration;
      _clock.forward(from: 0).whenComplete(() {
        if (mounted && _leaving) setState(() => _mounted = false);
      });
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scrubbed = ScentCueScrub.progressOf(context, widget.enter.duration);
    if (scrubbed != null) {
      return widget.visible
          ? CueVisual(
              frame: widget.enter.sample(scrubbed),
              edge: widget.edge,
              child: widget.child,
            )
          : const SizedBox.shrink();
    }
    if (!_mounted) return const SizedBox.shrink();
    final leaving = _leaving;
    return ExcludeSemantics(
      excluding: leaving,
      child: IgnorePointer(
        ignoring: leaving,
        child: ExcludeFocus(
          excluding: leaving,
          child: AnimatedBuilder(
            animation: _clock,
            child: widget.child,
            builder: (context, child) =>
                CueVisual(frame: _frame, edge: widget.edge, child: child!),
          ),
        ),
      ),
    );
  }
}

/// A repeating clock for waits (spinner, shimmer) that also obeys the bench.
mixin CueLoop<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  Duration get loopPeriod;

  late final loop = AnimationController(
    vsync: this,
    duration: loopPeriod,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// On the bench the timeline owns the phase, so the live loop stops and a
  /// paused frame stays paused.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ScentCueScrub.maybeOf(context) != null) {
      loop.stop();
    } else if (!loop.isAnimating) {
      loop.repeat();
    }
  }

  /// Phase in [0, 1): from the bench when scrubbed, otherwise the live loop.
  double loopPhase(BuildContext context) {
    final scrub = ScentCueScrub.maybeOf(context);
    if (scrub == null) return loop.value;
    final period = loopPeriod.inMicroseconds;
    return (scrub.elapsed.inMicroseconds % period) / period;
  }

  @override
  void dispose() {
    loop.dispose();
    super.dispose();
  }
}
