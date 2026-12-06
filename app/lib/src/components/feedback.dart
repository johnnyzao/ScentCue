import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../steel_theme.dart';
import 'component_motion.dart';
import 'component_theme.dart';

/// A short arc that turns while a real operation is pending.
///
/// It names nothing: adjacent text says what is being waited for.
class ScentCueSpinner extends StatefulWidget {
  const ScentCueSpinner({super.key, this.size = 16, this.color});

  final double size;
  final Color? color;

  @override
  State<ScentCueSpinner> createState() => _ScentCueSpinnerState();
}

class _ScentCueSpinnerState extends State<ScentCueSpinner>
    with SingleTickerProviderStateMixin, CueLoop<ScentCueSpinner> {
  @override
  Duration get loopPeriod => ScentCueTokens.spinner;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final color = widget.color ?? palette.accent;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: loop,
          builder: (context, _) => CustomPaint(
            painter: _Arc(
              color,
              color.withValues(alpha: .18),
              loopPhase(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _Arc extends CustomPainter {
  const _Arc(this.color, this.track, this.t);
  final Color color, track;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = math.max(1.6, size.shortestSide / 9);
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    // The head pulls ahead mid-turn and the tail catches up: one breath a turn.
    final start =
        -math.pi / 2 +
        math.pi * 2 * t +
        math.pi * Curves.easeInOutCubic.transform(t);
    final sweep = math.pi * (.28 + .42 * math.sin(math.pi * t));
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(_Arc old) =>
      old.t != t || old.color != color || old.track != track;
}

/// Mount only while a real operation is pending. Adjacent text names the wait.
///
/// Nothing shows if the answer arrives within 120 ms, and unmounting cuts the
/// spinner at once instead of finishing a turn.
class ScentCueWaitIndicator extends StatefulWidget {
  const ScentCueWaitIndicator({super.key, this.size = 16, this.color});

  final double size;
  final Color? color;

  @override
  State<ScentCueWaitIndicator> createState() => _ScentCueWaitIndicatorState();
}

class _ScentCueWaitIndicatorState extends State<ScentCueWaitIndicator> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(ScentCueTokens.wait, () => setState(() => _visible = true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scrub = ScentCueScrub.maybeOf(context);
    final visible = scrub == null
        ? _visible
        : scrub.elapsed >= ScentCueTokens.wait;
    final spinner = ScentCueSpinner(size: widget.size, color: widget.color);
    return SizedBox.square(
      dimension: widget.size,
      child: !visible
          ? null
          : scrub == null
          ? ScentCueBeat(
              motion: ScentCueMotion.reveal,
              onMount: true,
              edge: false,
              child: spinner,
            )
          : ScentCueScrub(
              elapsed: scrub.elapsed - ScentCueTokens.wait,
              layers: scrub.layers,
              child: ScentCueBeat(
                motion: ScentCueMotion.reveal,
                onMount: true,
                edge: false,
                child: spinner,
              ),
            ),
    );
  }
}

/// One coordinated light pass over every [ScentCueBone] it contains.
///
/// The band moves in the region's own coordinates, so the bones read as one
/// card waiting rather than separate blinking bars. It measures nothing.
class ScentCueShimmer extends StatefulWidget {
  const ScentCueShimmer({super.key, required this.child});
  final Widget child;

  @override
  State<ScentCueShimmer> createState() => _ScentCueShimmerState();
}

class _ScentCueShimmerState extends State<ScentCueShimmer>
    with SingleTickerProviderStateMixin, CueLoop<ScentCueShimmer> {
  @override
  Duration get loopPeriod => ScentCueTokens.shimmer;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final base = scentCueBoneColor(palette);
    final tint = Color.lerp(base, palette.accent, palette.dark ? .34 : .4)!;
    final layers = ScentCueScrub.maybeOf(context)?.layers ?? true;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: loop,
        child: widget.child,
        builder: (context, child) {
          if (!layers) return child!;
          final t = loopPhase(context);
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              final extent = math.max(80.0, bounds.width * .34);
              final mid = -extent + (bounds.width + extent * 2) * t;
              return LinearGradient(
                colors: [base, tint, base],
                stops: const [0, .5, 1],
              ).createShader(
                Rect.fromLTWH(mid - extent / 2, 0, extent, bounds.height),
              );
            },
            child: child,
          );
        },
      ),
    );
  }
}

Color scentCueBoneColor(SteelPalette palette) =>
    Color.lerp(palette.stage, palette.muted, palette.dark ? .2 : .24)!;

/// A placeholder shape. Give it the size of the content it stands in for.
class ScentCueBone extends StatelessWidget {
  const ScentCueBone({
    super.key,
    this.width,
    required this.height,
    this.radius = 6,
  });

  final double? width;
  final double height, radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: scentCueBoneColor(SteelPalette.of(context)),
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// The row geometry shared by a pending result and the result itself.
class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.leading,
    required this.title,
    required this.detail,
  });
  final Widget leading, title, detail;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 11,
    children: [
      SizedBox(width: 40, height: 42, child: leading),
      Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [title, detail],
        ),
      ),
    ],
  );
}

/// One fixed-height slot while content is pending. The loader owns no request.
class ScentCueResultSlot extends StatelessWidget {
  const ScentCueResultSlot({
    super.key,
    required this.loading,
    required this.skeleton,
    required this.title,
    required this.detail,
  });

  final bool loading, skeleton;
  final String title, detail;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final scale = MediaQuery.textScalerOf(context);
    return SizedBox(
      width: double.infinity,
      height: math.max(74, scale.scale(30) * 1.4 + 24),
      child: _SlotPanel(
        child: loading
            ? Semantics(
                label: 'A obter a ficha',
                liveRegion: true,
                child: ExcludeSemantics(
                  child: skeleton
                      ? ScentCueShimmer(
                          child: LayoutBuilder(
                            builder: (context, box) => _SlotRow(
                              leading: const ScentCueBone(height: 42),
                              title: ScentCueBone(
                                width: box.maxWidth * .5,
                                height: 11,
                              ),
                              detail: ScentCueBone(
                                width: box.maxWidth * .3,
                                height: 7,
                              ),
                            ),
                          ),
                        )
                      : const Center(child: ScentCueWaitIndicator(size: 18)),
                ),
              )
            : ScentCueBeat(
                motion: ScentCueMotion.arrive,
                onMount: true,
                edge: false,
                child: _SlotRow(
                  leading: Icon(Icons.science_outlined, color: palette.accent),
                  title: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  detail: Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: palette.muted, fontSize: 12),
                  ),
                ),
              ),
      ),
    );
  }
}

class _SlotPanel extends StatelessWidget {
  const _SlotPanel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.stage,
        border: Border.all(color: palette.line),
        borderRadius: BorderRadius.circular(ScentCueTokens.panel),
      ),
      child: Padding(padding: const EdgeInsets.all(12), child: child),
    );
  }
}

/// Progress of a real, counted task. It never advances on its own.
///
/// The bar travels to a new value in 230 ms. Reaching the end plays one sheen
/// along the bar, only when the caller reports completion.
class ScentCueProgress extends StatefulWidget {
  const ScentCueProgress({
    super.key,
    required this.value,
    required this.label,
    this.previous,
  }) : assert(value >= 0 && value <= 1);

  final double value;
  final String label;

  /// Starting value when the bench scrubs this bar; ignored otherwise.
  final double? previous;

  static const travel = Duration(milliseconds: 230);

  @override
  State<ScentCueProgress> createState() => _ScentCueProgressState();
}

class _ScentCueProgressState extends State<ScentCueProgress>
    with SingleTickerProviderStateMixin {
  late final _fill = AnimationController(
    vsync: this,
    duration: ScentCueProgress.travel,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  late double _from = widget.value;
  int _completions = 0;

  double get _painted =>
      _from +
      (widget.value - _from) * Curves.easeOutCubic.transform(_fill.value);

  @override
  void didUpdateWidget(covariant ScentCueProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == oldWidget.value) return;
    _from = _painted;
    _fill.forward(from: 0);
    if (widget.value == 1 && oldWidget.value < 1) _completions++;
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final scrub = ScentCueScrub.maybeOf(context);
    final bar = scrub == null
        ? AnimatedBuilder(
            animation: _fill,
            builder: (context, _) => _bar(palette, _painted, null),
          )
        : _bar(
            palette,
            (widget.previous ?? widget.value) +
                (widget.value - (widget.previous ?? widget.value)) *
                    Curves.easeOutCubic.transform(
                      ScentCueScrub.progressOf(
                        context,
                        ScentCueProgress.travel,
                      )!,
                    ),
            widget.value == 1 && (widget.previous ?? 1) < 1 ? 1 : null,
          );
    return Semantics(
      label: widget.label,
      value: '${(widget.value * 100).round()}%',
      child: ExcludeSemantics(child: bar),
    );
  }

  Widget _bar(SteelPalette palette, double painted, Object? scrubSignal) =>
      ScentCueBeat(
        motion: ScentCueMotion.complete,
        delay: ScentCueProgress.travel,
        signal: scrubSignal ?? (_completions == 0 ? null : _completions),
        builder: (context, t, child) => CustomPaint(
          painter: _Track(
            fill: painted,
            accent: palette.accent,
            track: palette.shelf,
            sheen: palette.canvas,
            frame: ScentCueMotion.complete.sample(t),
            layers: ScentCueScrub.maybeOf(context)?.layers ?? true,
          ),
          child: child,
        ),
        child: const SizedBox(height: 6, width: double.infinity),
      );
}

class _Track extends CustomPainter {
  const _Track({
    required this.fill,
    required this.accent,
    required this.track,
    required this.sheen,
    required this.frame,
    required this.layers,
  });

  final double fill;
  final Color accent, track, sheen;
  final CueFrame frame;
  final bool layers;

  @override
  void paint(Canvas canvas, Size size) {
    const height = 3.0;
    final y = (size.height - height) / 2;
    final radius = const Radius.circular(height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, y, size.width, height), radius),
      Paint()..color = track,
    );
    final width = size.width * fill.clamp(0.0, 1.0);
    if (width <= 0) return;
    final bar = Rect.fromLTWH(0, y, width, height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bar, radius),
      Paint()..color = accent,
    );
    if (!layers || frame.gleam < .01) return;
    final extent = math.max(36.0, size.width * .18);
    final mid = -extent / 2 + (width + extent) * frame.sweep;
    final clear = sheen.withValues(alpha: 0);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(bar.inflate(1.5), radius));
    canvas.drawRect(
      bar.inflate(1.5),
      Paint()
        ..shader = LinearGradient(
          colors: [
            clear,
            sheen.withValues(alpha: .7 * frame.gleam),
            clear,
          ],
        ).createShader(Rect.fromLTWH(mid - extent / 2, 0, extent, 1)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Track old) =>
      old.fill != fill ||
      old.frame != frame ||
      old.accent != accent ||
      old.track != track ||
      old.layers != layers;
}

/// A check drawn in two strokes: the ring closes, then the tick lands.
class ScentCueCheck extends StatelessWidget {
  const ScentCueCheck({super.key, this.size = 22, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ScentCueBeat(
      motion: ScentCueMotion.confirmation,
      onMount: true,
      edge: false,
      builder: (context, t, child) => CueVisual(
        frame: ScentCueMotion.confirmation.sample(t),
        child: CustomPaint(
          size: Size.square(size),
          painter: _CheckStroke(
            color ?? SteelPalette.of(context).accent,
            ring: cueTrack(t, const [(0, .08), (.44, 1)]),
            tick: cueTrack(t, const [(0, 0), (.3, 0), (.7, 1)]),
          ),
        ),
      ),
      child: const SizedBox.shrink(),
    ),
  );
}

class _CheckStroke extends CustomPainter {
  const _CheckStroke(this.color, {required this.ring, required this.tick});
  final Color color;
  final double ring, tick;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width / 12;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = stroke;
    canvas.drawArc(
      (Offset.zero & size).deflate(stroke),
      -math.pi / 2,
      math.pi * 2 * ring,
      false,
      paint,
    );
    if (tick <= 0) return;
    final s = size.width;
    final path = Path()
      ..moveTo(s * .3, s * .52)
      ..lineTo(s * .44, s * .66)
      ..lineTo(s * .71, s * .37);
    final metric = path.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0, metric.length * tick), paint);
  }

  @override
  bool shouldRepaint(_CheckStroke old) =>
      old.ring != ring || old.tick != tick || old.color != color;
}

/// A confirmed outcome. Mount it only after the operation has finished.
class ScentCueConfirmation extends StatelessWidget {
  const ScentCueConfirmation({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 11,
    children: [
      const ScentCueCheck(),
      Expanded(child: Text(message)),
    ],
  );
}

/// Shows a non-modal confirmation once a real operation has completed.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason>
showScentCueConfirmation(
  BuildContext context,
  String message, {
  double? width,
}) {
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  return messenger.showSnackBar(
    SnackBar(
      content: ScentCueConfirmation(message: message),
      width: width,
    ),
  );
}
