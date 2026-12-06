import 'package:material_ui/material_ui.dart';

const interfaceFont = 'Manrope';

TextStyle editorial(Color color, double size) => TextStyle(
  fontFamily: 'Newsreader',
  fontVariations: [
    const FontVariation('wght', 500),
    FontVariation('opsz', size.clamp(6, 72).toDouble()),
  ],
  fontSize: size,
  color: color,
  height: 1.05,
  letterSpacing: -size * .036,
);
