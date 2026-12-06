import 'package:material_ui/material_ui.dart';

import 'components/component_theme.dart';
import 'type_styles.dart';

export 'type_styles.dart' show editorial;

class SteelPalette extends ThemeExtension<SteelPalette> {
  const SteelPalette({
    required this.dark,
    required this.canvas,
    required this.stage,
    required this.shelf,
    required this.accent,
    required this.ink,
    required this.muted,
    required this.line,
    required this.segmentNicho,
    required this.segmentDesigner,
    required this.segmentArabe,
    required this.familyCitrico,
    required this.familyAromatico,
    required this.familyFloral,
    required this.familyAquatico,
    required this.familyChipre,
    required this.familyAmadeirado,
    required this.familyAmbar,
    required this.familyGourmand,
    required this.tierA,
    required this.tierB,
  });

  static const day = SteelPalette(
    dark: false,
    canvas: Color(0xfff0f2f1),
    stage: Color(0xffe1e6e7),
    shelf: Color(0xffbbc9cb),
    accent: Color(0xff35545f),
    ink: Color(0xff1c2328),
    muted: Color(0xff4b626b),
    line: Color(0xffc7d0d2),
    segmentNicho: Color(0xff873a82),
    segmentDesigner: Color(0xff2c6e8f),
    segmentArabe: Color(0xffa8561f),
    familyCitrico: Color(0xff867d04),
    familyAromatico: Color(0xff6e519d),
    familyFloral: Color(0xffba367c),
    familyAquatico: Color(0xff037687),
    familyChipre: Color(0xff2f7434),
    familyAmadeirado: Color(0xff6d4d37),
    familyAmbar: Color(0xffbb6802),
    familyGourmand: Color(0xff901d27),
    tierA: Color(0xff50565a),
    tierB: Color(0xffbcbfc0),
  );
  static const night = SteelPalette(
    dark: true,
    canvas: Color(0xff1c2328),
    stage: Color(0xff2c3a42),
    shelf: Color(0xff485a62),
    accent: Color(0xffa7bec7),
    ink: Color(0xfff0f2f1),
    muted: Color(0xffafbdc1),
    line: Color(0xff3f4e55),
    segmentNicho: Color(0xffe995e2),
    segmentDesigner: Color(0xff7cc3e0),
    segmentArabe: Color(0xffe8a36b),
    familyCitrico: Color(0xffebe050),
    familyAromatico: Color(0xffc3a5f9),
    familyFloral: Color(0xfffe80bc),
    familyAquatico: Color(0xff5ad0e7),
    familyChipre: Color(0xff8bd28d),
    familyAmadeirado: Color(0xffbd9981),
    familyAmbar: Color(0xffffb06e),
    familyGourmand: Color(0xffe26b6a),
    tierA: Color(0xffaeb2b3),
    tierB: Color(0xff444b4f),
  );

  final bool dark;
  final Color canvas, stage, shelf, accent, ink, muted, line;
  final Color segmentNicho, segmentDesigner, segmentArabe;
  final Color familyCitrico,
      familyAromatico,
      familyFloral,
      familyAquatico,
      familyChipre,
      familyAmadeirado,
      familyAmbar,
      familyGourmand;
  final Color tierA, tierB;

  Color get tierS => ink;
  Color get onTierS => canvas;
  Color get onTierA => canvas;
  Color get onTierB => ink;
  Color get tierEdge => muted;

  static SteelPalette of(BuildContext context) =>
      Theme.of(context).extension<SteelPalette>()!;

  ThemeData toTheme() {
    final brightness = dark ? Brightness.dark : Brightness.light;
    return withScentCueComponents(
      ThemeData(
        brightness: brightness,
        fontFamily: interfaceFont,
        visualDensity: VisualDensity.standard,
        extensions: [this],
        scaffoldBackgroundColor: canvas,
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: accent,
              brightness: brightness,
            ).copyWith(
              primary: accent,
              onPrimary: canvas,
              surface: canvas,
              onSurface: ink,
              onSurfaceVariant: muted,
            ),
      ),
      stage: stage,
      shelf: shelf,
      line: line,
    );
  }

  @override
  SteelPalette copyWith({
    bool? dark,
    Color? canvas,
    Color? stage,
    Color? shelf,
    Color? accent,
    Color? ink,
    Color? muted,
    Color? line,
    Color? segmentNicho,
    Color? segmentDesigner,
    Color? segmentArabe,
    Color? familyCitrico,
    Color? familyAromatico,
    Color? familyFloral,
    Color? familyAquatico,
    Color? familyChipre,
    Color? familyAmadeirado,
    Color? familyAmbar,
    Color? familyGourmand,
    Color? tierA,
    Color? tierB,
  }) => SteelPalette(
    dark: dark ?? this.dark,
    canvas: canvas ?? this.canvas,
    stage: stage ?? this.stage,
    shelf: shelf ?? this.shelf,
    accent: accent ?? this.accent,
    ink: ink ?? this.ink,
    muted: muted ?? this.muted,
    line: line ?? this.line,
    segmentNicho: segmentNicho ?? this.segmentNicho,
    segmentDesigner: segmentDesigner ?? this.segmentDesigner,
    segmentArabe: segmentArabe ?? this.segmentArabe,
    familyCitrico: familyCitrico ?? this.familyCitrico,
    familyAromatico: familyAromatico ?? this.familyAromatico,
    familyFloral: familyFloral ?? this.familyFloral,
    familyAquatico: familyAquatico ?? this.familyAquatico,
    familyChipre: familyChipre ?? this.familyChipre,
    familyAmadeirado: familyAmadeirado ?? this.familyAmadeirado,
    familyAmbar: familyAmbar ?? this.familyAmbar,
    familyGourmand: familyGourmand ?? this.familyGourmand,
    tierA: tierA ?? this.tierA,
    tierB: tierB ?? this.tierB,
  );

  @override
  SteelPalette lerp(SteelPalette? other, double t) {
    if (other == null) return this;
    return SteelPalette(
      dark: t < .5 ? dark : other.dark,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      stage: Color.lerp(stage, other.stage, t)!,
      shelf: Color.lerp(shelf, other.shelf, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      segmentNicho: Color.lerp(segmentNicho, other.segmentNicho, t)!,
      segmentDesigner: Color.lerp(segmentDesigner, other.segmentDesigner, t)!,
      segmentArabe: Color.lerp(segmentArabe, other.segmentArabe, t)!,
      familyCitrico: Color.lerp(familyCitrico, other.familyCitrico, t)!,
      familyAromatico: Color.lerp(familyAromatico, other.familyAromatico, t)!,
      familyFloral: Color.lerp(familyFloral, other.familyFloral, t)!,
      familyAquatico: Color.lerp(familyAquatico, other.familyAquatico, t)!,
      familyChipre: Color.lerp(familyChipre, other.familyChipre, t)!,
      familyAmadeirado: Color.lerp(
        familyAmadeirado,
        other.familyAmadeirado,
        t,
      )!,
      familyAmbar: Color.lerp(familyAmbar, other.familyAmbar, t)!,
      familyGourmand: Color.lerp(familyGourmand, other.familyGourmand, t)!,
      tierA: Color.lerp(tierA, other.tierA, t)!,
      tierB: Color.lerp(tierB, other.tierB, t)!,
    );
  }
}

TextStyle indexLabel(Color color) => TextStyle(
  fontSize: 10,
  fontVariations: const [FontVariation('wght', 700)],
  letterSpacing: 1.7,
  color: color,
);
