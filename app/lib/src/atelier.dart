import 'package:material_ui/material_ui.dart';

import 'fragrance.dart';
import 'steel_theme.dart';

// These outlines follow the source photographs at their native pixel size.
// Keep the full credit and the uncropped photograph on the detail page.
String campaignName(Fragrance f) => switch (f.id) {
  coolWaterId => 'Cool Water',
  ckOneId => 'CK One',
  millionId => '1 Million',
  _ => f.name,
};

const santalId = 'scento-le-labo-santal-33';
const cocoId = 'openfume-chanel-coco-mademoiselle';
const coolWaterId = 'scento-davidoff-cool-water-toilette';
const ckOneId = 'scento-calvin-klein-ck-one-toilette';
const millionId = 'scento-rabanne-1-million-toilette';
const _frames = {
  cocoId: Rect.fromLTRB(146, 17, 309, 293),
  coolWaterId: Rect.fromLTRB(52, 19, 213, 430),
  ckOneId: Rect.fromLTRB(8, 9, 228, 434),
  millionId: Rect.fromLTRB(94, 34, 237, 410),
};

class _Outline extends CustomClipper<Path> {
  const _Outline(this.id);
  final String id;
  @override
  Path getClip(Size size) {
    final frame = _frames[id]!;
    final path = switch (id) {
      cocoId =>
        Path()
          ..moveTo(169, 22)
          ..lineTo(276, 17)
          ..lineTo(285, 24)
          ..lineTo(285, 47)
          ..lineTo(275, 54)
          ..lineTo(249, 54)
          ..lineTo(248, 72)
          ..lineTo(254, 75)
          ..lineTo(254, 97)
          ..lineTo(303, 98)
          ..lineTo(308, 104)
          ..lineTo(309, 285)
          ..lineTo(304, 292)
          ..lineTo(150, 288)
          ..lineTo(146, 110)
          ..lineTo(151, 103)
          ..lineTo(198, 99)
          ..lineTo(198, 76)
          ..lineTo(204, 73)
          ..lineTo(204, 55)
          ..lineTo(175, 55)
          ..lineTo(167, 47)
          ..close(),
      coolWaterId =>
        Path()
          ..moveTo(115, 20)
          ..lineTo(152, 20)
          ..lineTo(152, 58)
          ..lineTo(159, 60)
          ..lineTo(159, 110)
          ..lineTo(205, 114)
          ..lineTo(213, 123)
          ..lineTo(211, 416)
          ..quadraticBezierTo(207, 430, 185, 428)
          ..lineTo(79, 430)
          ..quadraticBezierTo(54, 429, 52, 418)
          ..lineTo(53, 121)
          ..lineTo(61, 114)
          ..lineTo(108, 110)
          ..lineTo(109, 59)
          ..lineTo(115, 57)
          ..close(),
      millionId =>
        Path()
          ..moveTo(94, 64)
          ..quadraticBezierTo(94, 44, 109, 42)
          ..lineTo(187, 34)
          ..quadraticBezierTo(203, 35, 206, 48)
          ..lineTo(236, 90)
          ..lineTo(237, 381)
          ..lineTo(223, 400)
          ..lineTo(193, 410)
          ..lineTo(110, 399)
          ..quadraticBezierTo(94, 397, 94, 378)
          ..close(),
      _ =>
        Path()
          ..moveTo(82, 9)
          ..lineTo(154, 9)
          ..lineTo(157, 52)
          ..lineTo(150, 56)
          ..lineTo(155, 87)
          ..cubicTo(161, 108, 226, 104, 228, 156)
          ..lineTo(225, 390)
          ..quadraticBezierTo(220, 429, 201, 433)
          ..lineTo(38, 433)
          ..quadraticBezierTo(13, 433, 9, 389)
          ..lineTo(9, 150)
          ..cubicTo(19, 104, 77, 105, 82, 88)
          ..lineTo(86, 55)
          ..lineTo(80, 52)
          ..close(),
    };
    return path.transform(
      (Matrix4.identity()
            ..scaleByDouble(
              size.width / frame.width,
              size.height / frame.height,
              1,
              1,
            )
            ..translateByDouble(-frame.left, -frame.top, 0, 1))
          .storage,
    );
  }

  @override
  bool shouldReclip(_Outline oldClipper) => id != oldClipper.id;
}

class AtelierPhoto extends StatelessWidget {
  const AtelierPhoto(this.fragrance, {super.key});
  final Fragrance fragrance;
  @override
  Widget build(BuildContext context) {
    final id = fragrance.id;
    final rect = _frames[id];
    final asset = fragrance.photo!.asset;
    if (rect == null) {
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(160)),
        child: ColoredBox(
          color: Colors.white,
          child: Image.asset(
            asset,
            fit: id == santalId ? BoxFit.cover : BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      );
    }
    final original = switch (id) {
      cocoId => const Size(440, 370),
      ckOneId => const Size(236, 440),
      millionId => const Size(320, 440),
      _ => const Size(440, 440),
    };
    return Align(
      alignment: Alignment.bottomCenter,
      child: AspectRatio(
        aspectRatio: rect.width / rect.height,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            Positioned(
              bottom: -2,
              left: 2,
              right: -6,
              height: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x962a1103),
                      blurRadius: 6,
                      offset: Offset(2, 1),
                    ),
                    BoxShadow(
                      color: Color(0x592a1103),
                      blurRadius: 12,
                      spreadRadius: 3,
                      offset: Offset(8, 1),
                    ),
                  ],
                ),
              ),
            ),
            ClipPath(
              clipper: _Outline(id),
              child: FittedBox(
                fit: BoxFit.fill,
                child: SizedBox(
                  width: rect.width,
                  height: rect.height,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: -rect.left,
                        top: -rect.top,
                        width: original.width,
                        height: original.height,
                        child: Image.asset(
                          asset,
                          fit: BoxFit.fill,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PerfumeArch extends StatelessWidget {
  const PerfumeArch(this.fragrance, {super.key, required this.tag});
  final Fragrance fragrance;
  final String tag;
  @override
  Widget build(BuildContext context) {
    final p = SteelPalette.of(context);
    const arch = BorderRadius.vertical(top: Radius.circular(220));
    final isolated = _frames.containsKey(fragrance.id);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: arch,
        border: Border.all(color: p.shelf, width: .8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: ClipRRect(
          borderRadius: arch,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (isolated)
                Image.asset(
                  'assets/bottles/showcase.webp',
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  color: p.dark
                      ? const Color(0xff957865)
                      : const Color(0xfffcf6ef),
                  colorBlendMode: BlendMode.modulate,
                ),
              FractionallySizedBox(
                heightFactor: isolated ? .68 : 1,
                alignment: const Alignment(0, .15),
                child: Hero(tag: tag, child: AtelierPhoto(fragrance)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
