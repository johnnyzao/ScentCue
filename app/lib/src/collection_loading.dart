import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'components/component_theme.dart';
import 'navigation_motion.dart';
import 'shelf_stage.dart';
import 'steel_theme.dart';

/// A decorative cue mounted only while the local collection read is pending.
class CollectionLoadingStage extends StatefulWidget {
  const CollectionLoadingStage({super.key});

  @override
  State<CollectionLoadingStage> createState() => _CollectionLoadingStageState();
}

class _CollectionLoadingStageState extends State<CollectionLoadingStage>
    with SingleTickerProviderStateMixin {
  late final _ink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 930),
    animationBehavior: AnimationBehavior.preserve,
  );
  Timer? _wait;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    // Hide the decorative part of brief reads. This timer never gates data.
    _wait = Timer(ScentCueTokens.wait, () {
      if (!mounted) return;
      setState(() => _visible = true);
      _ink.forward();
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    _ink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final palette = SteelPalette.of(context);
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: shelfStageHeight(constraints.maxWidth),
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: ShelfBackdrop(palette)),
              if (_visible)
                RepaintBoundary(
                  child: CustomPaint(
                    key: const ValueKey('collection-mouillette'),
                    painter: _PaperCue(palette, _ink),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _PaperCue extends CustomPainter {
  _PaperCue(this.palette, this.clock) : super(repaint: clock);

  final SteelPalette palette;
  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    final slide = motionEase(t, 0, .24);
    final fall = math.pow(motionPhase(t, .11, .38), 1.65).toDouble();
    final s = math.min(size.width / 352, size.height / 220);
    final shift = Offset(lerpDouble(-44, 0, slide)!, 0);
    final angle = lerpDouble(-.24, -.13, slide)!;
    final paper = Color.lerp(
      SteelPalette.day.canvas,
      SteelPalette.day.shelf,
      palette.dark ? .42 : .08,
    )!;
    final ink = SteelPalette.day.ink;
    final outline = Path()
      ..moveTo(-112, -15)
      ..quadraticBezierTo(-122, -15, -122, -10)
      ..lineTo(-122, 10)
      ..quadraticBezierTo(-122, 15, -112, 15)
      ..lineTo(102, 20)
      ..quadraticBezierTo(120, 21, 122, 16)
      ..lineTo(122, -16)
      ..quadraticBezierTo(120, -21, 102, -20)
      ..close();

    canvas.save();
    canvas.translate(size.width / 2, size.height * .50);
    canvas.scale(s);
    if (slide > 0) {
      canvas.save();
      canvas.translate(shift.dx, shift.dy);
      canvas.rotate(angle);
      canvas.drawShadow(outline, ink.withValues(alpha: slide * .30), 4, false);
      canvas.drawPath(outline, Paint()..color = paper.withValues(alpha: slide));
      canvas.save();
      canvas.clipPath(outline);
      for (final y in [-8.0, -4.0, 5.0, 10.0]) {
        canvas.drawLine(
          Offset(-118, y),
          Offset(118, y * 1.16),
          Paint()..color = ink.withValues(alpha: slide * .055),
        );
      }
      final absorb = Curves.easeOutCubic.transform(motionPhase(t, .38, .85));
      if (absorb > 0) {
        final stain = Path()
          ..moveTo(-6, 0)
          ..quadraticBezierTo(-10, -5, -3, -9)
          ..quadraticBezierTo(5, -13, 12, -8)
          ..quadraticBezierTo(23, -10, 32, -6)
          ..quadraticBezierTo(46, -5, 48, 0)
          ..quadraticBezierTo(51, 7, 37, 8)
          ..quadraticBezierTo(24, 14, 12, 10)
          ..quadraticBezierTo(-3, 14, -6, 0)
          ..close();
        canvas.save();
        canvas.translate(-86, 0);
        canvas.scale(.07 + 3.78 * absorb, .20 + .80 * absorb);
        canvas.drawPath(
          stain,
          Paint()
            ..shader = LinearGradient(
              colors: [
                SteelPalette.day.accent.withValues(alpha: .38 * slide),
                SteelPalette.day.shelf.withValues(alpha: .56 * slide),
              ],
            ).createShader(stain.getBounds()),
        );
        canvas.restore();
      }
      canvas.restore();
      canvas.drawLine(
        const Offset(-62, -10),
        const Offset(-62, 10),
        Paint()..color = ink.withValues(alpha: .26 * slide),
      );
      _letter(
        canvas,
        'COMPOSIÇÃO',
        const Offset(-52, -11),
        ink,
        .72 * slide,
        size: 7,
        spacing: 1.15,
      );
      for (final (label, point, from) in [
        ('Saída', const Offset(-52, 0), .49),
        ('· Coração', const Offset(-18, 0), .57),
        ('· Fundo', const Offset(34, 0), .65),
      ]) {
        _letter(canvas, label, point, ink, motionEase(t, from, from + .17));
      }
      canvas.restore();
    }

    final drop = motionEase(t, .06, .16) * (1 - motionEase(t, .36, .41));
    if (drop > 0) {
      final contact = Offset(
        shift.dx - 86 * math.cos(angle),
        -86 * math.sin(angle),
      );
      canvas.translate(contact.dx, lerpDouble(-64, contact.dy, fall)!);
      final shape = Path()
        ..moveTo(0, -8)
        ..cubicTo(-2, -3, -6, 0, -6, 3)
        ..cubicTo(-6, 10, 6, 10, 6, 3)
        ..cubicTo(6, 0, 2, -3, 0, -8)
        ..close();
      canvas.drawPath(
        shape,
        Paint()..color = palette.accent.withValues(alpha: drop),
      );
      canvas.drawPath(
        Path()
          ..moveTo(-2, 0)
          ..quadraticBezierTo(-4, 2, -3, 4),
        Paint()
          ..color = SteelPalette.day.canvas.withValues(alpha: drop * .7)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  void _letter(
    Canvas canvas,
    String label,
    Offset point,
    Color ink,
    double opacity, {
    double size = 9,
    double spacing = 0,
  }) {
    if (opacity <= 0) return;
    final text = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: ink.withValues(alpha: opacity),
          fontFamily: 'Manrope',
          fontSize: size,
          fontWeight: FontWeight.w800,
          letterSpacing: spacing,
        ),
      ),
    )..layout();
    text.paint(canvas, point);
    text.dispose();
  }

  @override
  bool shouldRepaint(_PaperCue oldDelegate) =>
      oldDelegate.clock != clock || oldDelegate.palette != palette;
}
