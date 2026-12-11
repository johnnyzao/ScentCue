import 'locale.dart';
import 'atelier.dart';

import 'package:material_ui/material_ui.dart';

import 'bottle_viewer.dart';
import 'bottle_photo.dart';
import 'collection_entry.dart';
import 'motion_cues.dart';
import 'steel_theme.dart';

double shelfStageHeight(double width) => (width * .76).clamp(196.0, 282.0);

class ShelfStage extends StatelessWidget {
  const ShelfStage({
    super.key,
    required this.entries,
    required this.row,
    required this.onOpen,
    required this.selected,
    this.revealId,
    this.revealKey,
    this.arrivalId,
    this.arrivalSequence = 0,
  });

  final List<CollectionEntry> entries;
  final int row;
  final ValueChanged<CollectionEntry> onOpen;
  final String? selected, revealId;
  final GlobalKey? revealKey;
  final String? arrivalId;
  final int arrivalSequence;

  String _number(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth / 2;
        final stageHeight = shelfStageHeight(constraints.maxWidth);
        final pictureHeight = (w * 1.22).clamp(0.0, stageHeight - 33);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: stageHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: ShelfBackdrop(palette)),
                    Positioned(
                      top: 13,
                      left: 13,
                      child: Text(
                        context.t(
                          'PRATELEIRA ${_number(row + 1)}',
                          'SHELF ${_number(row + 1)}',
                        ),
                        style: indexLabel(
                          palette.dark ? palette.ink : palette.accent,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 17,
                      right: 0,
                      left: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final entry in entries)
                            SizedBox(
                              width: w,
                              height: pictureHeight,
                              child: _ShelfBottleTarget(
                                selected: selected == entry.id,
                                entry: entry,
                                arriving: entry.id == arrivalId
                                    ? arrivalSequence
                                    : null,
                                onOpen: () => onOpen(entry),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, entry) in entries.indexed)
                  SizedBox(
                    key: entry.id == revealId ? revealKey : null,
                    width: w,
                    child: _ShelfCaption(
                      entry: entry,
                      index: _number(row * 2 + i + 1),
                      selected: selected == entry.id,
                      onOpen: () => onOpen(entry),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

String _initial(CollectionEntry entry) {
  final text = entry.house.trim().isEmpty
      ? entry.name.trim()
      : entry.house.trim();
  return text.isEmpty ? '' : text.characters.first.toUpperCase();
}

class _ShelfBottleTarget extends StatefulWidget {
  const _ShelfBottleTarget({
    required this.entry,
    required this.onOpen,
    required this.selected,
    this.arriving,
  });

  final CollectionEntry entry;
  final VoidCallback onOpen;
  final bool selected;
  final int? arriving;

  @override
  State<_ShelfBottleTarget> createState() => _ShelfBottleTargetState();
}

class _ShelfBottleTargetState extends State<_ShelfBottleTarget>
    with SingleTickerProviderStateMixin {
  final _states = WidgetStatesController();
  late double _scaleTarget = widget.selected ? 1.055 : 1;
  late final _scale = AnimationController.unbounded(
    vsync: this,
    value: _scaleTarget,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void initState() {
    super.initState();
    _states.addListener(_retargetScale);
  }

  @override
  void didUpdateWidget(covariant _ShelfBottleTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _retargetScale();
  }

  void _retargetScale() {
    final pressed = _states.value.contains(WidgetState.pressed);
    final next = (widget.selected ? 1.055 : 1.0) * (pressed ? .956 : 1.0);
    if (_scaleTarget == next) return;
    final controller = _scale;
    _scaleTarget = next;
    controller.animateTo(
      next,
      duration: Duration(milliseconds: pressed ? 85 : 215),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _states.dispose();
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final entry = widget.entry;
    final asset = entry.fragrance?.assetId;
    final photo = entry.fragrance?.photo;
    final hero = photo?.depiction == PhotoDepiction.bottle
        ? Padding(
            padding: const EdgeInsets.fromLTRB(11, 10, 11, 8),
            child: PerfumeArch(entry.fragrance!, tag: entry.id),
          )
        : asset != null
        ? Hero(
            tag: entry.id,
            child: BottlePicture(assetId: asset),
          )
        : Padding(
            padding: const EdgeInsets.fromLTRB(9, 12, 9, 6),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.canvas,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(100),
                ),
                border: Border.all(color: palette.shelf),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      children: [
                        Text(
                          _initial(entry),
                          style: editorial(
                            palette.accent,
                            54,
                          ).copyWith(fontStyle: FontStyle.italic),
                        ),
                        SizedBox(
                          width: 32,
                          child: Divider(color: palette.shelf),
                        ),
                        Text(
                          context.t('Sem fotografia', 'No photograph'),
                          style: TextStyle(color: palette.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
    return Semantics(
      selected: widget.selected,
      child: TextButton(
        statesController: _states,
        onPressed: widget.onOpen,
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          padding: const EdgeInsets.symmetric(horizontal: 3),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (asset != null)
              Align(
                alignment: const Alignment(0, .93),
                child: FractionallySizedBox(
                  widthFactor: .77,
                  child: Container(
                    height: 17,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: .55,
                        colors: [
                          Colors.black.withValues(
                            alpha: palette.dark ? .56 : .32,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            AnimatedBuilder(
              animation: _scale,
              child: widget.arriving == null
                  ? hero
                  : BottleArrival(key: ValueKey(widget.arriving), child: hero),
              builder: (context, child) => Transform.scale(
                scale: _scale.value,
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            ),
            Semantics(
              label: context.t(
                'Abrir frasco de ${entry.name}',
                'Open ${entry.name}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShelfCaption extends StatelessWidget {
  const _ShelfCaption({
    required this.entry,
    required this.index,
    required this.selected,
    required this.onOpen,
  });
  final CollectionEntry entry;
  final String index;
  final bool selected;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final volume = entry.volume;
    return Semantics(
      selected: selected,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 11, 9, 7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  index,
                  if (entry.house.isNotEmpty) entry.house.toUpperCase(),
                ].join(' / '),
                style: indexLabel(palette.accent),
              ),
              const SizedBox(height: 5),
              Text(
                entry.name,
                style: !entry.example
                    ? editorial(palette.ink, 24)
                    : const TextStyle(
                        fontSize: 15,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
              ),
              const SizedBox(height: 5),
              Text(
                [
                  if (volume != null)
                    '${context.english ? volume : volume.toString().replaceAll('.', ',')} ml',
                  if (entry.kind == 'sample') context.t('Amostra', 'Sample'),
                  if (entry.kind == 'decant') 'Decant',
                  if (entry.example) context.t('Exemplo', 'Example'),
                  if (entry.fragrance?.assetId != null &&
                      entry.fragrance?.photo == null)
                    context.t('Estudo 3D', '3D study'),
                  if (!entry.example && entry.strength.isNotEmpty)
                    entry.strength,
                  if (!entry.example &&
                      entry.fragrance?.hasBottlePicture == true &&
                      volume == null)
                    context.t('Sem volume', 'No volume'),
                ].join(' · '),
                style: TextStyle(fontSize: 11, color: palette.muted),
              ),
              Visibility(
                visible: selected,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    context.t('Selecionado', 'Selected'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: palette.accent,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShelfBackdrop extends CustomPainter {
  const ShelfBackdrop(this.palette);
  final SteelPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    final plane = Rect.fromLTRB(0, h - 36, w, h - 17);
    final edge = Rect.fromLTRB(0, plane.bottom, w, h);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.38, -.43),
          radius: 1.03,
          colors: [
            Color.lerp(palette.stage, palette.shelf, palette.dark ? .92 : .20)!,
            palette.stage,
            Color.lerp(palette.stage, palette.canvas, .28)!,
          ],
          stops: const [0, .64, 1],
        ).createShader(rect),
    );
    canvas.drawRect(
      plane,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(palette.stage, palette.canvas, .45)!,
            palette.shelf,
          ],
        ).createShader(plane),
    );
    canvas.drawRect(
      edge,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.shelf,
            Color.lerp(palette.shelf, palette.canvas, .62)!,
          ],
        ).createShader(edge),
    );
    canvas.drawLine(
      Offset(0, edge.top + .5),
      Offset(w, edge.top + .5),
      Paint()..color = palette.accent.withValues(alpha: .64),
    );
    canvas.drawLine(
      Offset(0, h - .5),
      Offset(w, h - .5),
      Paint()..color = palette.ink.withValues(alpha: .19),
    );
  }

  @override
  bool shouldRepaint(ShelfBackdrop oldDelegate) =>
      oldDelegate.palette != palette;
}
