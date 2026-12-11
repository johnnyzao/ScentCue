import 'locale.dart';

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'motion_cues.dart';
import 'navigation_motion.dart';
import 'steel_theme.dart';

const turntableFrameCount = 60;
const turntableStartFrame = 4;
const turntableCover = 'assets/bottles/turntable/cover.webp';
const _frameWidth = 300.0;
const _frameHeight = 352.0;
const _framesPerPage = 10;
const _columns = 5;
const _baseline = .942;
const _ground = .816;

Future<List<ui.Image>> loadTurntable() => Future.wait(
  List.generate(turntableFrameCount ~/ _framesPerPage, (index) async {
    final bytes = await rootBundle.load('assets/bottles/turntable/$index.webp');
    final codec = await ui.instantiateImageCodec(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }),
  cleanUp: (image) => image.dispose(),
);

class BottleShowcase extends StatelessWidget {
  const BottleShowcase({
    super.key,
    required this.photo,
    required this.render,
    required this.interactive,
  });
  final Widget photo;
  final Widget? render;
  final bool interactive;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final height = (constraints.maxWidth * .82).clamp(236.0, 340.0);
      final bottleHeight = height * .755;
      final floor = height * _ground;
      return ClipRRect(
        key: const ValueKey('showcase-stage'),
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: height,
          width: constraints.maxWidth,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xffe6d5b9)),
              Image.asset(
                'assets/bottles/showcase.webp',
                fit: BoxFit.fill,
                excludeFromSemantics: true,
              ),
              Positioned.fill(
                top: floor,
                child: IgnorePointer(
                  child: ClipRect(
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (bounds) => const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x52ffffff), Color(0x00ffffff)],
                        stops: [0, .91],
                      ).createShader(bounds),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: 0,
                            right: 0,
                            top: -bottleHeight * (1 - _baseline) * .67,
                            height: bottleHeight,
                            child: ImageFiltered(
                              imageFilter: ui.ImageFilter.blur(
                                sigmaX: 1.2,
                                sigmaY: 1.8,
                              ),
                              child: Transform.scale(
                                scaleY: .67,
                                alignment: Alignment.topCenter,
                                child: Transform.flip(
                                  flipY: true,
                                  child:
                                      render ??
                                      Image.asset(
                                        turntableCover,
                                        fit: BoxFit.contain,
                                        excludeFromSemantics: true,
                                      ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const IgnorePointer(
                child: CustomPaint(painter: _ContactShadow()),
              ),
              Positioned(
                top: floor - bottleHeight * _baseline,
                left: 0,
                right: 0,
                height: bottleHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Opacity(opacity: render == null ? 1 : 0, child: photo),
                    ?render,
                  ],
                ),
              ),
              const _ShowcaseArrival(),
              Positioned(
                left: 15,
                top: 14,
                child: Text(
                  context.t('MONTRA', 'SHOWCASE'),
                  style: indexLabel(const Color(0xff59472e)),
                ),
              ),
              if (interactive) ...[
                const Positioned(right: 11, top: 10, child: _StageTag('360°')),
                Positioned(
                  right: 11,
                  bottom: 10,
                  child: _StageTag(
                    context.t('ARRASTA PARA RODAR', 'DRAG TO ROTATE'),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// The light follows the bottle’s 1.5 s flight, pools where it lands and
/// dissipates by 2.3 s. It never moves the bottle or the hit area, so
/// rotation works from the first available frame.
class _ShowcaseArrival extends StatelessWidget {
  const _ShowcaseArrival();

  @override
  Widget build(BuildContext context) => MotionBeat(
    duration: const Duration(milliseconds: 2300),
    child: const SizedBox.expand(),
    builder: (context, progress, child) {
      if (progress >= 1) return child!;
      return IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            key: const ValueKey('showcase-arrival-light'),
            painter: _ArrivalLight(progress),
            child: child,
          ),
        ),
      );
    },
  );
}

class _ArrivalLight extends CustomPainter {
  const _ArrivalLight(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final clear = motionEase(progress, 0, .6);
    if (clear < 1) {
      canvas.drawRect(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xff3d2920).withValues(alpha: .12 * (1 - clear)),
              const Color(0xff332013).withValues(alpha: .32 * (1 - clear)),
            ],
          ).createShader(area),
      );
    }

    // Lands at 1.5 / 2.3 of the beat, while the bottle is lowered.
    final pool =
        motionEase(progress, .4, .66) *
        (1 - Curves.easeInOutSine.transform(motionPhase(progress, .66, 1)));
    if (pool > .005) {
      final spot = Rect.fromCenter(
        center: Offset(size.width * .507, size.height * _ground),
        width: size.height * .92,
        height: size.height * .26,
      );
      canvas.drawOval(
        spot,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xfffff0d4).withValues(alpha: .2 * pool),
              const Color(0x00fff0d4),
            ],
          ).createShader(spot),
      );
    }

    final t = motionPhase(progress, .12, .92);
    if (t <= 0 || t >= 1) return;
    final intensity = math.sin(math.pi * t);
    final x =
        ui.lerpDouble(-.22, 1.46, Curves.easeInOutSine.transform(t))! *
        size.width;
    final shaft = Rect.fromCenter(
      center: Offset(x, size.height / 2),
      width: size.width * .37,
      height: size.height,
    );

    canvas.save();
    canvas.transform(
      Float64List.fromList([1, 0, 0, 0, -.38, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
    );
    canvas.drawRect(
      shaft,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0x00fff1d2),
            const Color(0xffffefcf).withValues(alpha: intensity * .2),
            const Color(0xfffef9eb).withValues(alpha: intensity * .07),
            const Color(0x00fff1d2),
          ],
          stops: const [0, .45, .57, 1],
        ).createShader(shaft),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArrivalLight old) => progress != old.progress;
}

class _StageTag extends StatelessWidget {
  const _StageTag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xeafff8ec),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0x44715532)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        text,
        style: indexLabel(const Color(0xff59472e))
            .copyWith(fontSize: 9, letterSpacing: 1),
      ),
    ),
  );
}

class TurntableFrame extends StatelessWidget {
  const TurntableFrame({super.key, required this.pages, required this.index});
  final List<ui.Image> pages;
  final int index;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _FramePainter(
      pages[index ~/ _framesPerPage],
      index % _framesPerPage,
    ),
  );
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.page, this.slot);
  final ui.Image page;
  final int slot;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = slot % _columns * _frameWidth;
    final sy = slot ~/ _columns * _frameHeight;
    final fit = applyBoxFit(
      BoxFit.contain,
      const Size(_frameWidth, _frameHeight),
      size,
    );
    canvas.drawImageRect(
      page,
      Rect.fromLTWH(sx, sy, _frameWidth, _frameHeight),
      Alignment.center.inscribe(fit.destination, Offset.zero & size),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) => page != old.page || slot != old.slot;
}

class _ContactShadow extends CustomPainter {
  const _ContactShadow();
  @override
  void paint(Canvas canvas, Size size) => canvas.drawOval(
    Rect.fromCenter(
      center: Offset(size.width * .507, size.height * _ground),
      width: size.height * .38,
      height: size.height * .039,
    ),
    Paint()
      ..color = const Color(0x65402d18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );

  @override
  bool shouldRepaint(_ContactShadow old) => false;
}
