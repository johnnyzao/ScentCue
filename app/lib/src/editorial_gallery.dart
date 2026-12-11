import 'package:material_ui/material_ui.dart';

import 'fragrance.dart';
import 'atelier.dart';
import 'bottle_photo.dart';
import 'locale.dart';
import 'motion_cues.dart';
import 'navigation_motion.dart';
import 'offline_catalogue.dart';
import 'steel_theme.dart';

// Only bottle photographs already attributed to this exact edition are
// eligible for the cover. The same records open the full credit sheet.
const coverIds = [cocoId, santalId, coolWaterId];
List<Fragrance> covers(OfflineCatalogue catalogue) => [
  for (final id in coverIds)
    if (catalogue.byId[id] case final f?)
      if (f.photo?.depiction == PhotoDepiction.bottle) f,
];

class EditorialGallery extends StatefulWidget {
  const EditorialGallery({
    super.key,
    required this.items,
    required this.open,
    required this.wishlist,
    this.heroTag,
  });
  final List<Fragrance> items;
  final ValueChanged<Fragrance> open;
  final bool wishlist;
  final String? heroTag;
  @override
  State<EditorialGallery> createState() => _EditorialGalleryState();
}

class _EditorialGalleryState extends State<EditorialGallery> {
  int page = 0;
  late final controller = PageController(keepPage: false);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void go(int i) {
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpToPage(i);
    } else {
      controller.animateToPage(
        i,
        duration: const Duration(milliseconds: 540),
        curve: const Cubic(.23, .76, .15, 1),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.wishlist
        ? widget.items.reversed.toList()
        : widget.items;
    final p = SteelPalette.of(context), t = context.t;
    if (list.isEmpty) return const SizedBox.shrink();
    return AspectRatio(
      aspectRatio: 1.21,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: controller,
            itemCount: list.length,
            onPageChanged: (v) => setState(() => page = v),
            itemBuilder: (context, index) {
              final f = list[index];
              final moody = f.id == coolWaterId || p.dark;
              final ink = moody
                  ? const Color(0xfffff5e1)
                  : const Color(0xff352015);
              final field = moody
                  ? const Color(0xff2e1b10)
                  : const Color(0xffffedda);
              void open() => widget.open(f);
              return Tooltip(
                message: t('Abrir ficha', 'Open fragrance'),
                child: Semantics(
                  button: true,
                  onTap: open,
                  label: '${f.house} · ${f.name} · ${f.concentration}',
                  child: GestureDetector(
                    onTap: open,
                    excludeFromSemantics: true,
                    behavior: HitTestBehavior.opaque,
                    child: ExcludeSemantics(
                      child: LayoutBuilder(
                        builder: (c, b) {
                          final w = b.maxWidth, h = b.maxHeight;
                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              ColoredBox(color: field),
                              MotionBeat(
                                duration: const Duration(milliseconds: 1450),
                                builder: (c, x, child) => Transform.scale(
                                  alignment: const Alignment(.4, .42),
                                  scale: 1 + .08 * (1 - motionEase(x, 0, 1)),
                                  child: child,
                                ),
                                child: Image.asset(
                                  'assets/bottles/atelier.jpg',
                                  fit: BoxFit.fill,
                                  color: moody ? const Color(0xffbb957e) : null,
                                  colorBlendMode: BlendMode.modulate,
                                ),
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      field.withValues(alpha: moody ? .95 : .5),
                                      field.withValues(
                                        alpha: moody ? .84 : .40,
                                      ),
                                      field.withValues(alpha: 0),
                                    ],
                                    stops: const [0, .30, .68],
                                  ),
                                ),
                              ),
                              if (f.id == santalId)
                                Positioned.fill(
                                  child: Hero(
                                    tag: widget.heroTag ?? 'cover-${f.id}',
                                    child: ShaderMask(
                                      blendMode: BlendMode.dstIn,
                                      shaderCallback: (r) =>
                                          const LinearGradient(
                                            colors: [
                                              Colors.transparent,
                                              Colors.white,
                                              Colors.white,
                                            ],
                                            stops: [.34, .62, 1],
                                          ).createShader(r),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Positioned(
                                            top: 0,
                                            bottom: 0,
                                            left: w * .23,
                                            width: w * .99,
                                            child: Image.asset(
                                              f.photo!.asset,
                                              fit: BoxFit.cover,
                                              excludeFromSemantics: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Positioned(
                                  left: w * .535,
                                  width: w * .317,
                                  top: h * .112,
                                  height: h * .595,
                                  child: MotionBeat(
                                    duration: const Duration(
                                      milliseconds: 1180,
                                    ),
                                    builder: (c, x, child) =>
                                        Transform.translate(
                                          offset: Offset(
                                            0,
                                            -24 *
                                                (1 -
                                                    Curves.easeOutBack
                                                        .transform(
                                                          motionPhase(
                                                            x,
                                                            0,
                                                            .92,
                                                          ),
                                                        )),
                                          ),
                                          child: Opacity(
                                            opacity: motionEase(x, 0, .34),
                                            child: child,
                                          ),
                                        ),
                                    child: Hero(
                                      tag: widget.heroTag ?? 'cover-${f.id}',
                                      child: AtelierPhoto(f),
                                    ),
                                  ),
                                ),
                              Positioned(
                                left: w * .055,
                                width: w * .473,
                                top: h * .14,
                                height: h * .58,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    alignment: Alignment.centerLeft,
                                    child: SizedBox(
                                      width: 193,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          _Rise(
                                            0,
                                            Text(
                                              f.house.toUpperCase(),
                                              style: indexLabel(ink).copyWith(
                                                letterSpacing: 3.1,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 17),
                                          _Rise(
                                            .13,
                                            f.id == cocoId
                                                ? Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        'Coco',
                                                        style: editorial(
                                                          ink,
                                                          55,
                                                        ).copyWith(height: .94),
                                                      ),
                                                      Text(
                                                        'Mademoiselle',
                                                        style:
                                                            editorial(
                                                              ink,
                                                              35,
                                                            ).copyWith(
                                                              fontStyle:
                                                                  FontStyle
                                                                      .italic,
                                                            ),
                                                      ),
                                                    ],
                                                  )
                                                : Text(
                                                    campaignName(f),
                                                    style: editorial(ink, 48)
                                                        .copyWith(
                                                          fontStyle:
                                                              FontStyle.italic,
                                                        ),
                                                  ),
                                          ),
                                          const SizedBox(height: 5),
                                          _Rise(
                                            .21,
                                            Text(
                                              switch (f.concentration) {
                                                'EDP' => 'Eau de parfum',
                                                'EDT' => 'Eau de toilette',
                                                _ => f.concentration,
                                              },
                                              style: TextStyle(
                                                color: ink,
                                                fontSize: 14,
                                                letterSpacing: .5,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 22),
                                          _Rise(
                                            .32,
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  color: ink,
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 17,
                                                        vertical: 12,
                                                      ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Flexible(
                                                        child: Text(
                                                          t(
                                                            'Ver perfume',
                                                            'Discover',
                                                          ),
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            color: field,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 13),
                                                      Icon(
                                                        Icons.arrow_forward,
                                                        size: 17,
                                                        color: field,
                                                      ),
                                                    ],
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
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (list.length > 1)
            Positioned(
              left: 8,
              bottom: 3,
              child: Row(
                children: [
                  for (int i = 0; i < list.length; i++)
                    Semantics(
                      selected: page == i,
                      button: true,
                      label: t(
                        'Fotografia ${i + 1} de ${list.length}',
                        'Photo ${i + 1} of ${list.length}',
                      ),
                      child: InkWell(
                        onTap: () => go(i),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: AnimatedContainer(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 300),
                              curve: Curves.easeOutCubic,
                              width: i == page ? 32 : 14,
                              height: 2,
                              color:
                                  (p.dark || list[page].id == coolWaterId
                                          ? const Color(0xfffff2dc)
                                          : const Color(0xff352015))
                                      .withValues(alpha: i == page ? 1 : .5),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Rise extends StatelessWidget {
  const _Rise(this.delay, this.child);
  final double delay;
  final Widget child;
  @override
  Widget build(BuildContext context) => MotionBeat(
    duration: const Duration(milliseconds: 920),
    child: child,
    builder: (c, x, body) {
      final rise = motionEase(x, delay, delay + .65);
      return Transform.translate(
        offset: Offset(0, 17 * (1 - rise)),
        child: Opacity(opacity: rise, child: body),
      );
    },
  );
}

// The approved 03B silhouette from identity/assets/brand/scent-cue/curva-day.svg.
class GlassMark extends CustomPainter {
  const GlassMark(this.palette);
  final SteelPalette palette;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64, size.height / 64);
    final ink = Paint()..color = palette.ink;
    final accent = Paint()..color = palette.accent;
    canvas.drawPath(
      Path()
        ..moveTo(23, 7)
        ..lineTo(41, 7)
        ..lineTo(44, 11)
        ..lineTo(44, 18)
        ..lineTo(20, 18)
        ..lineTo(20, 11)
        ..close(),
      accent,
    );
    canvas.drawRect(const Rect.fromLTWH(27, 18, 10, 6), ink);
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..moveTo(21, 23)
        ..lineTo(42, 23)
        ..lineTo(53, 32)
        ..lineTo(49, 48)
        ..quadraticBezierTo(47, 53, 39, 58)
        ..lineTo(24, 58)
        ..quadraticBezierTo(16, 54, 14, 48)
        ..lineTo(10, 32)
        ..close()
        ..moveTo(17.9, 31.6)
        ..relativeCubicTo(1.6, 9.2, 7.5, 17, 18.9, 21.7)
        ..relativeCubicTo(-5.3, .8, -12, -1.6, -16.2, -6.1)
        ..relativeCubicTo(-3.7, -3.9, -5.4, -8.5, -5.5, -13)
        ..close(),
      ink,
    );
    canvas.drawPath(
      Path()
        ..moveTo(42, 23)
        ..lineTo(53, 32)
        ..lineTo(49, 48)
        ..quadraticBezierTo(47, 53, 39, 58)
        ..relativeLineTo(5.2, -13)
        ..relativeLineTo(-3.4, -11)
        ..close(),
      accent..color = palette.accent.withValues(alpha: .79),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(GlassMark old) => old.palette != palette;
}
