import 'locale.dart';

import 'package:material_ui/material_ui.dart';

import 'components/component_theme.dart';
import 'steel_theme.dart';

/// The three perfume segments that have a distinct shape and colour in the
/// Scent Cue identity. Other catalogue segments (such as «Casa histórica» and
/// «Artesanal») stay text-only without a shape.
enum ScentSegment {
  nicho('Nicho', 'Casas independentes e de autor'),
  designer('Designer', 'Casas de moda e grande distribuição'),
  arabe('Árabe', 'Casas do Médio Oriente, oud e âmbar');

  const ScentSegment(this.label, this.description);

  final String label, description;

  Color color(SteelPalette palette) => switch (this) {
    ScentSegment.nicho => palette.segmentNicho,
    ScentSegment.designer => palette.segmentDesigner,
    ScentSegment.arabe => palette.segmentArabe,
  };

  /// Maps a stored segment or tradition string to its identity mark, or `null`
  /// when the label should be shown without a shape.
  static ScentSegment? fromLabel(String? value) {
    if (value == null) return null;
    final key = value.trim().toLowerCase();
    return switch (key) {
      'nicho' => ScentSegment.nicho,
      'designer' => ScentSegment.designer,
      'árabe' ||
      'arabe' ||
      'perfumaria árabe' ||
      'perfumaria arabe' => ScentSegment.arabe,
      _ => null,
    };
  }
}

/// The eight olfactory families of the Scent Cue identity.
enum ScentFamily {
  citrico('Cítrico'),
  aromatico('Aromático'),
  floral('Floral'),
  aquatico('Aquático'),
  chipre('Chipre'),
  amadeirado('Amadeirado'),
  ambar('Âmbar'),
  gourmand('Gourmand');

  const ScentFamily(this.label);

  final String label;

  Color color(SteelPalette palette) => switch (this) {
    ScentFamily.citrico => palette.familyCitrico,
    ScentFamily.aromatico => palette.familyAromatico,
    ScentFamily.floral => palette.familyFloral,
    ScentFamily.aquatico => palette.familyAquatico,
    ScentFamily.chipre => palette.familyChipre,
    ScentFamily.amadeirado => palette.familyAmadeirado,
    ScentFamily.ambar => palette.familyAmbar,
    ScentFamily.gourmand => palette.familyGourmand,
  };

  /// Resolves an olfactory family or accord name to its closest identity
  /// family. Accords (`Frutado`, `Almiscarado`, `Mineral`, `Terroso`) keep
  /// their own name in the UI while borrowing the colour and glyph of their
  /// nearest family.
  static ScentFamily? resolve(String? value) {
    if (value == null) return null;
    final key = value.trim().toLowerCase();
    return switch (key) {
      'cítrico' || 'citrico' => ScentFamily.citrico,
      'aromático' || 'aromatico' => ScentFamily.aromatico,
      'floral' || 'frutado' => ScentFamily.floral,
      'aquático' || 'aquatico' || 'mineral' => ScentFamily.aquatico,
      'chipre' || 'terroso' => ScentFamily.chipre,
      'amadeirado' => ScentFamily.amadeirado,
      'âmbar' || 'ambar' || 'almiscarado' => ScentFamily.ambar,
      'gourmand' => ScentFamily.gourmand,
      _ => null,
    };
  }
}

/// Ink-scale tiers, from filled (`S`) to dashed outline (`D`).
enum ScentTier {
  s('S', 'Assinatura', 'Assinatura, comprava outra vez sem pensar'),
  a('A', 'Excelente', 'Excelente, uso com frequência'),
  b('B', 'Bom', 'Bom, depende da ocasião'),
  c('C', 'Correto', 'Correto, sem chama'),
  d('D', 'Não é para mim', 'Não é para mim');

  const ScentTier(this.letter, this.shortLabel, this.description);

  final String letter, shortLabel, description;

  String get semanticLabel => 'Tier $letter, ${shortLabel.toLowerCase()}';
}

/// Geometric segment mark drawn on a 22×22 grid: diamond (Nicho), circle
/// (Designer) or arch (Árabe).
class ScentSegmentShape extends StatelessWidget {
  const ScentSegmentShape(
    this.segment, {
    super.key,
    this.size = 16,
    this.color,
    this.semanticLabel,
  });

  final ScentSegment segment;
  final double size;
  final Color? color;

  /// Leave `null` when paired with visible text; provide when standalone.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final fill = color ?? segment.color(SteelPalette.of(context));
    final painted = SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _SegmentPainter(segment, fill)),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: painted);
    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: true,
      child: painted,
    );
  }
}

class _SegmentPainter extends CustomPainter {
  const _SegmentPainter(this.segment, this.color);

  final ScentSegment segment;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 22;
    final sy = size.height / 22;
    canvas.save();
    canvas.scale(sx, sy);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    switch (segment) {
      case ScentSegment.nicho:
        canvas.drawPath(
          Path()
            ..moveTo(11, 2)
            ..lineTo(20, 11)
            ..lineTo(11, 20)
            ..lineTo(2, 11)
            ..close(),
          paint,
        );
      case ScentSegment.designer:
        canvas.drawCircle(const Offset(11, 11), 9, paint);
      case ScentSegment.arabe:
        canvas.drawPath(
          Path()
            ..moveTo(3, 20)
            ..lineTo(3, 11)
            ..quadraticBezierTo(3, 4, 11, 2)
            ..quadraticBezierTo(19, 4, 19, 11)
            ..lineTo(19, 20)
            ..close(),
          paint,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SegmentPainter old) =>
      segment != old.segment || color != old.color;
}

/// Pill tag for a segment or perfumery tradition. Shows the geometric mark
/// beside the name for Nicho, Designer and Árabe, and text only for other
/// values such as «Casa histórica» or «Artesanal».
class ScentSegmentTag extends StatelessWidget {
  const ScentSegmentTag(this.label, {super.key, this.segment});

  final String label;
  final ScentSegment? segment;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final resolved = segment ?? ScentSegment.fromLabel(label);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Color.lerp(palette.canvas, palette.stage, .5),
        border: Border.all(color: palette.line),
        borderRadius: BorderRadius.circular(ScentCueTokens.pill),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(resolved == null ? 11 : 9, 6, 11, 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            if (resolved != null) ScentSegmentShape(resolved, size: 13),
            Flexible(
              child: Text(
                facetLabel(context, label),
                style: TextStyle(color: palette.ink, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Olfactory family glyph drawn on a 16×16 grid.
class ScentFamilyGlyph extends StatelessWidget {
  const ScentFamilyGlyph(
    this.family, {
    super.key,
    this.size = 16,
    this.color,
    this.semanticLabel,
  });

  final ScentFamily family;
  final double size;
  final Color? color;

  /// Leave `null` when paired with visible text; provide when standalone.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? family.color(SteelPalette.of(context));
    final painted = SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _FamilyGlyphPainter(family, tint)),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: painted);
    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: true,
      child: painted,
    );
  }
}

class _FamilyGlyphPainter extends CustomPainter {
  const _FamilyGlyphPainter(this.family, this.color);

  final ScentFamily family;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 16, size.height / 16);
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    switch (family) {
      case ScentFamily.citrico:
        canvas.drawPath(
          Path()
            ..moveTo(8, 15)
            ..lineTo(2.4, 4.4)
            ..arcToPoint(
              const Offset(13.6, 4.4),
              radius: const Radius.circular(12),
            )
            ..close(),
          fill,
        );
      case ScentFamily.aromatico:
        canvas.drawPath(
          Path()
            ..moveTo(8, 15)
            ..lineTo(8, 2)
            ..moveTo(8, 6.5)
            ..lineTo(4.5, 3.8)
            ..moveTo(8, 6.5)
            ..lineTo(11.5, 3.8)
            ..moveTo(8, 11)
            ..lineTo(4, 8)
            ..moveTo(8, 11)
            ..lineTo(12, 8),
          stroke,
        );
      case ScentFamily.floral:
        for (final center in const [
          Offset(8, 4.2),
          Offset(11.8, 8),
          Offset(8, 11.8),
          Offset(4.2, 8),
        ]) {
          canvas.drawCircle(center, 3.2, fill);
        }
      case ScentFamily.aquatico:
        for (final y in const [5.5, 11.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(1.5, y)
              ..cubicTo(3.5, y - 2, 6, y - 2, 8, y)
              ..cubicTo(10, y + 2, 12.5, y + 2, 14.5, y),
            stroke,
          );
        }
      case ScentFamily.chipre:
        for (final center in const [
          Offset(8, 4.8),
          Offset(4.6, 11.2),
          Offset(11.4, 11.2),
        ]) {
          canvas.drawCircle(center, 3.1, fill);
        }
      case ScentFamily.amadeirado:
        canvas.drawPath(
          Path()
            ..moveTo(8, 1.5)
            ..lineTo(14.2, 11.5)
            ..lineTo(1.8, 11.5)
            ..close(),
          fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6.9, 10.5, 2.2, 4.5),
            const Radius.circular(.6),
          ),
          fill,
        );
      case ScentFamily.ambar:
        canvas.drawPath(
          Path()
            ..moveTo(4.8, 2.2)
            ..lineTo(11.2, 2.2)
            ..lineTo(15, 8)
            ..lineTo(11.2, 13.8)
            ..lineTo(4.8, 13.8)
            ..lineTo(1, 8)
            ..close(),
          fill,
        );
      case ScentFamily.gourmand:
        for (final origin in const [
          Offset(1.5, 1.5),
          Offset(8.6, 1.5),
          Offset(1.5, 8.6),
          Offset(8.6, 8.6),
        ]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              origin & const Size(5.9, 5.9),
              const Radius.circular(1.3),
            ),
            fill,
          );
        }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FamilyGlyphPainter old) =>
      family != old.family || color != old.color;
}

/// Pill chip pairing a family glyph with its name (or an accord's name).
class ScentFamilyChip extends StatelessWidget {
  const ScentFamilyChip(this.family, {super.key, this.label});

  final ScentFamily family;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.canvas,
        border: Border.all(color: palette.line),
        borderRadius: BorderRadius.circular(ScentCueTokens.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 7, 13, 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            ScentFamilyGlyph(family, size: 16),
            Text(
              label ?? family.label,
              style: TextStyle(
                color: palette.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ink-scale tier badge (`S`–`D`). Uses neutral ink fills and outlines, never
/// the action accent.
class ScentTierBadge extends StatelessWidget {
  const ScentTierBadge(
    this.tier, {
    super.key,
    this.width = 48,
    this.height = 48,
    this.radius = 14,
    this.fontSize = 22,
    this.decorative = false,
  });

  final ScentTier tier;
  final double width, height, radius, fontSize;
  final bool decorative;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final Color? fill;
    final Color foreground;
    final Color? outline;
    var dashed = false;
    switch (tier) {
      case ScentTier.s:
        fill = palette.tierS;
        foreground = palette.onTierS;
        outline = null;
      case ScentTier.a:
        fill = palette.tierA;
        foreground = palette.onTierA;
        outline = null;
      case ScentTier.b:
        fill = palette.tierB;
        foreground = palette.onTierB;
        outline = null;
      case ScentTier.c:
        fill = null;
        foreground = palette.ink;
        outline = palette.tierEdge;
      case ScentTier.d:
        fill = null;
        foreground = palette.muted;
        outline = palette.tierEdge;
        dashed = true;
    }

    final letter = Text(
      tier.letter,
      style: TextStyle(
        color: foreground,
        fontSize: fontSize,
        height: 1,
        fontVariations: const [FontVariation('wght', 750)],
      ),
    );

    final Widget box;
    if (dashed && outline != null) {
      box = SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _DashedRRectPainter(
            color: outline,
            radius: radius,
            strokeWidth: 2,
          ),
          child: Center(child: letter),
        ),
      );
    } else {
      box = Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(radius),
          border: outline == null ? null : Border.all(color: outline, width: 2),
        ),
        child: letter,
      );
    }

    if (decorative) return ExcludeSemantics(child: box);
    return Semantics(
      label: tier.semanticLabel,
      image: true,
      excludeSemantics: true,
      child: box,
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  final Color color;
  final double radius, strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset,
        inset,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular((radius - inset).clamp(0, radius)),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    const dash = 5.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) =>
      color != old.color ||
      radius != old.radius ||
      strokeWidth != old.strokeWidth;
}
