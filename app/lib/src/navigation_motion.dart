import 'locale.dart';

import 'dart:math' as math;
import 'dart:ui' as ui show Gradient, lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'steel_theme.dart';

double motionPhase(double time, double start, double end) =>
    ((time - start) / (end - start)).clamp(0, 1);

double motionEase(double time, double start, double end) =>
    Curves.easeOutCubic.transform(motionPhase(time, start, end));

typedef _Pill = ({double slot, double opacity, double scale});
typedef _IconMotion = ({double tone, double lift});

/// One clock for the ray, landing and incoming page. Retargeting samples what
/// is on screen now, so a quick second tap does not restart at a stale slot.
class ScentCueTabMotion {
  ScentCueTabMotion(TickerProvider vsync)
    : clock = AnimationController(
        vsync: vsync,
        value: 1,
        animationBehavior: AnimationBehavior.preserve,
      );

  final AnimationController clock;
  int _target = 0;
  double _direction = 1, _carryGlow = 0;
  Offset _origin = Offset.zero;
  _Pill _originPill = (slot: 0, opacity: 1, scale: 1);
  List<_IconMotion> _originIcons = List.generate(
    3,
    (index) => (tone: index == 0 ? 1 : 0, lift: 0),
  );

  int get target => _target;
  double get _t => clock.value;
  double get _flight => motionPhase(_t, .07, .56);
  double get glow => math.max(
    _carryGlow * (1 - motionPhase(_t, 0, .32)),
    math.sin(math.pi * motionPhase(_t, .07, .76)).clamp(0, 1),
  );

  Offset get head => _point(_flight);

  Offset _point(double flight) {
    if (flight <= 0) return _origin;
    if (flight >= 1) return Offset(_target.toDouble(), 0);
    final travel = flight * flight * (3 - 2 * flight);
    return Offset(
      ui.lerpDouble(_origin.dx, _target.toDouble(), travel)!,
      _origin.dy * (1 - travel) - 15 * math.sin(math.pi * travel),
    );
  }

  _Pill get _pill {
    if (_t < .45) {
      final shrink = motionEase(_t, 0, .32);
      return (
        slot: _originPill.slot,
        opacity: _originPill.opacity * (1 - shrink),
        scale: _originPill.scale * (1 - .24 * shrink),
      );
    }
    final landing = motionEase(_t, .46, .88);
    return (
      slot: _target.toDouble(),
      opacity: landing,
      scale: .79 + .21 * landing,
    );
  }

  _IconMotion _icon(int index) {
    final old = _originIcons[index];
    final active = _target == index;
    final tone = active ? motionEase(_t, .18, .70) : motionEase(_t, 0, .39);
    final landing = active
        ? math.sin(math.pi * motionPhase(_t, .48, .93))
        : 0.0;
    return (
      tone: ui.lerpDouble(old.tone, active ? 1 : 0, tone)!,
      lift: old.lift * (1 - motionEase(_t, 0, .39)) + landing,
    );
  }

  // The old pane retreats first, the new one settles as the spark lands.
  // Capture all three poses when a tap interrupts an in-flight transition.
  final _starts = [
    (dx: 0.0, opacity: 1.0),
    (dx: 0.0, opacity: 0.0),
    (dx: 0.0, opacity: 0.0),
  ];
  ({double dx, double opacity}) pose(int tab) {
    final active = tab == _target;
    final start = _starts[tab];
    final travel = motionEase(_t, 0, .67);
    final fade = active ? motionEase(_t, 0, .63) : motionEase(_t, 0, .55);
    return (
      dx: ui.lerpDouble(start.dx, active ? 0 : -_direction, travel)!,
      opacity: ui.lerpDouble(start.opacity, active ? 1 : 0, fade)!,
    );
  }

  Offset offsetFor(int tab) {
    final remaining = pose(tab).dx;
    return Offset(27 * remaining, 9 * remaining.abs());
  }

  Offset get panelOffset => offsetFor(_target);
  double get panelOpacity => pose(_target).opacity;

  void select(int next) {
    if (next == _target) return;
    final current = List.generate(3, pose);
    _starts.setAll(0, current);
    if (_starts[next].opacity == 0) {
      _starts[next] = (dx: next > _target ? 1.0 : -1.0, opacity: .70);
    }
    _origin = head;
    _originPill = _pill;
    _carryGlow = glow;
    _originIcons = List.generate(3, _icon);
    final distance = (next - _target).abs();
    _direction = next > _target ? 1 : -1;
    _target = next;
    clock.duration = Duration(milliseconds: distance == 1 ? 570 : 630);
    clock.forward(from: 0);
  }

  void dispose() => clock.dispose();
}

class TabCurtain extends StatelessWidget {
  const TabCurtain({
    super.key,
    required this.motion,
    required this.index,
    required this.child,
  });
  final ScentCueTabMotion motion;
  final int index;
  final Widget child;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: motion.clock,
    child: child,
    builder: (c, body) {
      final pose = motion.pose(index);
      final active = motion.target == index;
      return Offstage(
        offstage: !active && pose.opacity == 0,
        child: IgnorePointer(
          ignoring: !active,
          child: ExcludeSemantics(
            excluding: !active,
            child: Transform.translate(
              offset: motion.offsetFor(index),
              child: Opacity(
                opacity: active
                    ? pose.opacity
                    : pose.opacity * (1 - motion.panelOpacity),
                alwaysIncludeSemantics: active,
                child: body,
              ),
            ),
          ),
        ),
      );
    },
  );
}

class ScentCueNavigationBar extends StatelessWidget {
  const ScentCueNavigationBar({
    super.key,
    required this.motion,
    required this.selectedIndex,
    required this.onSelected,
  });

  final ScentCueTabMotion motion;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _tabs = [
    (label: 'Prateleira', icon: Icons.shelves, selected: Icons.shelves),
    (label: 'Explorar', icon: Icons.explore_outlined, selected: Icons.explore),
    (label: 'Desejos', icon: Icons.bookmark_border, selected: Icons.bookmark),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    const height = 66.0;
    const labelHeight = 1.2;
    final font = MediaQuery.textScalerOf(context).scale(12).clamp(12, 15.6);
    final iconY = (height - (font * labelHeight + 4)) / 2;
    return ColoredBox(
      color: palette.canvas,
      child: SafeArea(
        top: false,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _TrailPainter(
                      motion: motion,
                      palette: palette,
                      iconY: iconY,
                    ),
                  ),
                ),
              ),
            ),
            NavigationBar(
              height: height,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              indicatorColor: Colors.transparent,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              labelPadding: const EdgeInsets.only(top: 4),
              labelTextStyle: WidgetStateProperty.resolveWith(
                (states) => TextStyle(
                  height: labelHeight,
                  fontSize: 12,
                  fontWeight: states.contains(WidgetState.selected)
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: states.contains(WidgetState.selected)
                      ? palette.ink
                      : palette.muted,
                ),
              ),
              elevation: 0,
              animationDuration: Duration.zero,
              selectedIndex: selectedIndex,
              onDestinationSelected: onSelected,
              destinations: [
                for (final (index, tab) in _tabs.indexed)
                  NavigationDestination(
                    label: context.t(
                      tab.label,
                      const ['Shelf', 'Explore', 'Wishlist'][index],
                    ),
                    icon: AnimatedBuilder(
                      animation: motion.clock,
                      builder: (context, _) {
                        final cue = motion._icon(index);
                        return Transform.translate(
                          offset: Offset(0, -3.2 * cue.lift),
                          transformHitTests: false,
                          child: Transform.scale(
                            scale: 1 + .13 * cue.lift,
                            transformHitTests: false,
                            child: Icon(
                              index == selectedIndex ? tab.selected : tab.icon,
                              color: Color.lerp(
                                palette.muted,
                                palette.accent,
                                cue.tone,
                              ),
                              size: 23,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TrailPainter extends CustomPainter {
  _TrailPainter({
    required this.motion,
    required this.palette,
    required this.iconY,
  }) : super(repaint: motion.clock);

  final ScentCueTabMotion motion;
  final SteelPalette palette;
  final double iconY;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 3;
    Offset project(Offset slot) =>
        Offset((slot.dx + .5) * cell, iconY + slot.dy);
    final width = math.min(63.0, cell * .76);
    final t = motion.clock.value;
    final ink = palette.accent;
    canvas.drawLine(
      Offset.zero,
      Offset(size.width, 0),
      Paint()..color = palette.line,
    );

    final pill = motion._pill;
    if (pill.opacity > 0) {
      final shape = _capsule(
        project(Offset(pill.slot, 0)),
        width * pill.scale,
        32,
      );
      canvas.drawRRect(
        shape,
        Paint()..color = ink.withValues(alpha: .10 * pill.opacity),
      );
      canvas.drawRRect(
        shape,
        Paint()
          ..color = ink.withValues(alpha: .42 * pill.opacity)
          ..style = PaintingStyle.stroke,
      );
    }
    if (t >= 1) return;

    final halo = motionPhase(t, .44, .91);
    if (halo > 0 && halo < 1) {
      final scale = .56 + halo * .65;
      final center = project(Offset(motion.target.toDouble(), 0));
      canvas.drawRRect(
        _capsule(center, width * scale, 34 * scale),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.15
          ..color = ink.withValues(alpha: math.sin(math.pi * halo) * .68),
      );
    }

    // The two sprays leave the centre clear so the icon remains readable.
    final burst = motionPhase(t, .48, .99);
    if (burst > 0 && burst < 1) {
      final center = project(Offset(motion.target.toDouble(), 0));
      final fade = math.sin(math.pi * burst);
      for (final sign in [-1, 1]) {
        for (var i = 0; i < 4; i++) {
          final angle = (i - 1.6) * .36;
          final radius =
              14 + (18 + i * 2) * Curves.easeOutCubic.transform(burst);
          final tip =
              center +
              Offset(
                sign * radius * math.cos(angle),
                radius * math.sin(angle) - burst * 3,
              );
          final paint = Paint()
            ..color = ink.withValues(alpha: fade * .95)
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 1.4;
          canvas.drawLine(
            tip,
            tip + Offset(sign * fade * (i.isEven ? 5 : 2), fade * angle * 3),
            paint,
          );
        }
      }
    }
    final strength = motion.glow;
    if (strength < .005) return;
    final head = project(motion.head);
    final end = motion._flight;
    final start = math.max(0.0, end - .4 * (1 - motionPhase(t, .57, .78)));
    final tail = project(motion._point(start));
    if ((head - tail).distance > .2) {
      final path = Path()..moveTo(tail.dx, tail.dy);
      for (var i = 1; i <= 8; i++) {
        final p = project(motion._point(ui.lerpDouble(start, end, i / 8)!));
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 9
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3)
          ..color = ink.withValues(alpha: .56 * strength),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2.45
          ..shader = ui.Gradient.linear(tail, head, [
            ink.withValues(alpha: .04 * strength),
            ink.withValues(alpha: strength),
          ]),
      );
    }
    final gold = palette.dark
        ? const Color(0xffffd990)
        : const Color(0xffc77716);
    canvas.drawCircle(
      head,
      13,
      Paint()
        ..shader = ui.Gradient.radial(head, 13, [
          gold.withValues(alpha: strength),
          gold.withValues(alpha: 0),
        ]),
    );
    canvas.drawCircle(
      head,
      4.1,
      Paint()
        ..color = (palette.dark ? palette.ink : ink).withValues(
          alpha: strength,
        ),
    );
    canvas.drawCircle(
      head,
      2.4,
      Paint()..color = Colors.white.withValues(alpha: strength),
    );
  }

  RRect _capsule(Offset center, double width, double height) =>
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: width, height: height),
        Radius.circular(height / 2),
      );

  @override
  bool shouldRepaint(_TrailPainter oldDelegate) =>
      motion != oldDelegate.motion ||
      palette != oldDelegate.palette ||
      iconY != oldDelegate.iconY;
}
