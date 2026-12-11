import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'navigation_motion.dart';
import 'steel_theme.dart';

// Keep the app's designed timing without overriding the platform's other
// accessibility signals or changing the native form transition.
mixin _ScentCueRouteTiming<T> on TransitionRoute<T> {
  @override
  AnimationController createAnimationController() => AnimationController(
    duration: transitionDuration,
    reverseDuration: reverseTransitionDuration,
    debugLabel: debugLabel,
    vsync: navigator!,
    animationBehavior: AnimationBehavior.preserve,
  );
}

class ScentCuePageRoute<T> extends PageRouteBuilder<T>
    with _ScentCueRouteTiming<T> {
  ScentCuePageRoute({
    required super.pageBuilder,
    required super.transitionsBuilder,
    required super.transitionDuration,
    required super.reverseTransitionDuration,
  });
}

class ScentCueMaterialPageRoute<T> extends MaterialPageRoute<T>
    with _ScentCueRouteTiming<T> {
  ScentCueMaterialPageRoute({required super.builder});
}

/// The perfume page opens at a product-presentation pace.
const detailEntrance = Duration(milliseconds: 1500);

/// Driven by the raw route time (the Hero uses a linear curve). The bottle
/// follows the Material arc with a long, visible deceleration, rides a little
/// above that path and is then lowered gently onto the showcase floor.
class PresentationFlightTween extends RectTween {
  PresentationFlightTween({super.begin, super.end});

  static const _travel = Cubic(.3, 0, .12, 1);

  @override
  Rect? lerp(double t) {
    if (begin == null || end == null) return super.lerp(t);
    final rect = MaterialRectArcTween(
      begin: begin,
      end: end,
    ).lerp(_travel.transform(motionPhase(t, 0, .86)));
    final carry =
        motionEase(t, 0, .3) *
        (1 - Curves.easeInOutSine.transform(motionPhase(t, .58, 1)));
    return rect.shift(Offset(0, -.05 * end!.height * carry));
  }
}

/// Reveals supporting content without moving the Hero's landing rectangle.
class RouteReveal extends StatelessWidget {
  const RouteReveal({
    super.key,
    required this.child,
    this.start = .12,
    this.end = .87,
    this.travel = const Offset(0, 12),
  });

  final Widget child;
  final double start, end;
  final Offset travel;

  @override
  Widget build(BuildContext context) {
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null ||
        MediaQuery.maybeDisableAnimationsOf(context) == true) {
      return child;
    }
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = motionEase(animation.value, start, end);
        return Transform.translate(
          offset: travel * (1 - t),
          transformHitTests: false,
          child: Opacity(opacity: .6 + .4 * t, child: child),
        );
      },
    );
  }
}

class MotionBeat extends StatefulWidget {
  const MotionBeat({
    super.key,
    required this.duration,
    required this.builder,
    required this.child,
  });

  final Duration duration;
  final ValueWidgetBuilder<double> builder;
  final Widget child;

  @override
  State<MotionBeat> createState() => _MotionBeatState();
}

class _MotionBeatState extends State<MotionBeat>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: widget.duration,
    animationBehavior: AnimationBehavior.preserve,
  )..forward();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true
      ? widget.builder(context, 1, widget.child)
      : AnimatedBuilder(
          animation: _clock,
          builder: (context, child) =>
              widget.builder(context, _clock.value, child),
          child: widget.child,
        );
}

class ChosenPerfumeCue extends StatelessWidget {
  const ChosenPerfumeCue({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => MotionBeat(
    duration: const Duration(milliseconds: 310),
    child: child,
    builder: (context, t, child) {
      final settle = Curves.easeOutBack.transform(t);
      return Transform.translate(
        offset: Offset(0, 9 * (1 - settle)),
        child: Opacity(opacity: .7 + .3 * motionEase(t, 0, .74), child: child),
      );
    },
  );
}

/// A short confirmed-arrival cue, anchored to the new bottle's own shelf slot.
class BottleArrival extends StatelessWidget {
  const BottleArrival({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return MotionBeat(
      duration: const Duration(milliseconds: 620),
      child: child,
      builder: (context, t, child) {
        final prepare = math.sin(math.pi * motionPhase(t, 0, .23));
        final settle = Curves.easeOutBack.transform(motionPhase(t, .16, .86));
        return Stack(
          fit: StackFit.passthrough,
          children: [
            if (t > .14 && t < 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ShelfGleam(
                      color: palette.accent,
                      progress: motionPhase(t, .14, .96),
                    ),
                  ),
                ),
              ),
            Transform.translate(
              offset: Offset(0, 12 * (1 - settle) + 1.8 * prepare),
              transformHitTests: false,
              child: Transform.scale(
                scaleX: .93 + .07 * settle + .055 * prepare,
                scaleY: .93 + .07 * settle - .07 * prepare,
                alignment: Alignment.bottomCenter,
                transformHitTests: false,
                child: child,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ShelfGleam extends CustomPainter {
  const _ShelfGleam({required this.color, required this.progress});

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final at = Offset(size.width / 2, size.height * .94);
    final intensity = math.sin(math.pi * progress).clamp(0, 1).toDouble();
    final expansion = Curves.easeOutCubic.transform(progress);
    canvas.drawOval(
      Rect.fromCenter(
        center: at,
        width: size.width * (.28 + .56 * expansion),
        height: 7 + 11 * expansion,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = color.withValues(alpha: .64 * intensity),
    );
    for (final (angle, distance) in [
      (-2.87, .36),
      (-2.32, .44),
      (-.93, .38),
      (-.27, .45),
    ]) {
      final direction = Offset(math.cos(angle), math.sin(angle));
      final p = at + direction * (size.width * (.22 + distance * expansion));
      final q = p + direction * (2 + 5 * intensity);
      canvas.drawLine(
        p,
        q,
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.6
          ..color = color.withValues(alpha: .75 * intensity),
      );
    }
  }

  @override
  bool shouldRepaint(_ShelfGleam oldDelegate) =>
      color != oldDelegate.color || progress != oldDelegate.progress;
}
