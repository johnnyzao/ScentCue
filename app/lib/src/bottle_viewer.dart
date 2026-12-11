import 'locale.dart';

import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'bottle_photo.dart';
import 'bottle_showcase.dart';
import 'motion_cues.dart';
import 'steel_theme.dart';

const _frontAngle = 2;

class BottleViewer extends StatefulWidget {
  const BottleViewer({
    super.key,
    required this.name,
    required this.assetId,
    this.bottlePhoto,
    this.heroTag,
    this.turntableLoader = loadTurntable,
  });

  final String name;
  final String? assetId, heroTag;
  final BottlePhoto? bottlePhoto;
  final Future<List<ui.Image>> Function() turntableLoader;

  @override
  State<BottleViewer> createState() => _BottleViewerState();
}

class _BottleViewerState extends State<BottleViewer> {
  List<ui.Image>? _frames;
  double _position = turntableStartFrame.toDouble(), _swipe = 0;
  int _angle = _frontAngle;
  bool _dragging = false;

  bool get _showcase => widget.assetId == 'armaf';
  int get _frame => _position.round() % turntableFrameCount;
  bool get _interactive => _showcase ? _frames != null : widget.assetId != null;

  @override
  void initState() {
    super.initState();
    if (_showcase) _load();
  }

  Future<void> _load() async {
    try {
      final pages = await widget.turntableLoader();
      if (mounted) {
        setState(() => _frames = pages);
      } else {
        for (final page in pages) {
          page.dispose();
        }
      }
    } catch (_) {
      // The cover remains available if a turntable asset cannot be decoded.
    }
  }

  @override
  void dispose() {
    for (final page in _frames ?? const <ui.Image>[]) {
      page.dispose();
    }
    super.dispose();
  }

  void _step(int direction) => setState(() {
    if (_showcase) {
      _position = (_position + direction) % turntableFrameCount;
    } else {
      _angle = (_angle + direction) % 3;
    }
  });

  String _valueAt(int change) => _showcase
      ? context.t(
          'Ângulo ${((_frame + change) % turntableFrameCount) * 6} graus',
          'Angle ${((_frame + change) % turntableFrameCount) * 6} degrees',
        )
      : context.t(
          '${(_angle + change) % 3 + 1} de 3',
          '${(_angle + change) % 3 + 1} of 3',
        );

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _step(-1);
    } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _step(1);
    } else if (event.logicalKey == LogicalKeyboardKey.home) {
      setState(() {
        _position = turntableStartFrame.toDouble();
        _angle = _frontAngle;
      });
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final pages = _frames;
    if (widget.assetId == null && widget.bottlePhoto == null) {
      return const SizedBox.shrink();
    }
    final picture = _showcase
        ? Image.asset(
            turntableCover,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          )
        : BottlePicture(
            assetId: widget.assetId,
            bottlePhoto: widget.bottlePhoto,
            angle: _angle,
          );
    final photo = widget.heroTag == null
        ? picture
        : Hero(
            tag: widget.heroTag!,
            curve: Curves.linear,
            reverseCurve: Curves.fastOutSlowIn.flipped,
            createRectTween: (begin, end) =>
                PresentationFlightTween(begin: begin, end: end),
            child: picture,
          );
    final real = widget.assetId == null ? widget.bottlePhoto : null;
    if (real != null) {
      return Semantics(
        image: true,
        label: context.t(
          '${real.label} de ${widget.name}',
          '${real.depiction == PhotoDepiction.bottle ? "Bottle" : "Packaging"} photo of ${widget.name}',
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: ColoredBox(
                color: Colors.white,
                child: AspectRatio(
                  aspectRatio: real.depiction == PhotoDepiction.bottle
                      ? 1.18
                      : 1.55,
                  child: photo,
                ),
              ),
            ),
            const SizedBox(height: 12),
            ExcludeSemantics(
              child: Text(
                context.t(
                  real.label.toUpperCase(),
                  real.depiction == PhotoDepiction.bottle
                      ? 'BOTTLE PHOTO'
                      : 'PACKAGING PHOTO',
                ),
                style: indexLabel(palette.muted),
              ),
            ),
          ],
        ),
      );
    }
    final scene = _showcase
        ? BottleShowcase(
            photo: photo,
            render: pages == null || _frame == turntableStartFrame
                ? null
                : TurntableFrame(pages: pages, index: _frame),
            interactive: _interactive,
          )
        : ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-.18, -.35),
                  radius: .9,
                  colors: [
                    Color.lerp(palette.stage, palette.shelf, .74)!,
                    palette.stage,
                  ],
                ),
              ),
              child: SizedBox(
                height: 254,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    photo,
                    Positioned(
                      top: 13,
                      left: 13,
                      child: Text(
                        context.t(
                          'VISTA ${_angle + 1} DE 3',
                          'VIEW ${_angle + 1} OF 3',
                        ),
                        style: indexLabel(
                          palette.dark ? palette.ink : palette.accent,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 11,
                      right: 12,
                      left: 13,
                      child: Text(
                        context.t(
                          'Desliza para ver outro ângulo',
                          'Swipe to see another angle',
                        ),
                        style: TextStyle(color: palette.muted, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

    if (widget.assetId == null) return scene;

    return LayoutBuilder(
      builder: (context, constraints) => Focus(
        canRequestFocus: _interactive,
        onKeyEvent: _interactive ? _key : null,
        child: Semantics(
          label: _interactive
              ? (_showcase
                    ? context.t(
                        'Rotação 360° de ${widget.name}',
                        '360° view of ${widget.name}',
                      )
                    : context.t(
                        'Vistas de ${widget.name}',
                        'Views of ${widget.name}',
                      ))
              : null,
          value: _interactive ? _valueAt(0) : null,
          increasedValue: _interactive ? _valueAt(1) : null,
          decreasedValue: _interactive ? _valueAt(-1) : null,
          onIncrease: _interactive ? () => _step(1) : null,
          onDecrease: _interactive ? () => _step(-1) : null,
          excludeSemantics: _interactive,
          child: MouseRegion(
            cursor: _dragging
                ? SystemMouseCursors.grabbing
                : _interactive
                ? SystemMouseCursors.grab
                : SystemMouseCursors.basic,
            child: GestureDetector(
              key: const ValueKey('bottle-rotation-surface'),
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: !_interactive
                  ? null
                  : (_) => setState(() {
                      _dragging = true;
                      _swipe = 0;
                    }),
              onHorizontalDragUpdate: !_interactive
                  ? null
                  : (event) {
                      _swipe += event.delta.dx;
                      if (_showcase) {
                        setState(
                          () => _position =
                              (_position -
                                  event.delta.dx *
                                      turntableFrameCount /
                                      (constraints.maxWidth * 1.25)) %
                              turntableFrameCount,
                        );
                      }
                    },
              onHorizontalDragEnd: !_interactive
                  ? null
                  : (_) {
                      if (!_showcase && _swipe.abs() > 19) {
                        _step(_swipe > 0 ? -1 : 1);
                      }
                      setState(() => _dragging = false);
                    },
              onHorizontalDragCancel: !_interactive
                  ? null
                  : () => setState(() => _dragging = false),
              child: scene,
            ),
          ),
        ),
      ),
    );
  }
}

class BottlePicture extends StatelessWidget {
  const BottlePicture({
    super.key,
    required this.assetId,
    this.bottlePhoto,
    this.angle = _frontAngle,
  });
  final String? assetId;
  final BottlePhoto? bottlePhoto;
  final int angle;

  @override
  Widget build(BuildContext context) {
    final path = assetId == null
        ? bottlePhoto?.asset
        : 'assets/bottles/${assetId}_$angle.png';
    if (path == null) return const SizedBox.shrink();
    return Image.asset(
      path,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }
}
