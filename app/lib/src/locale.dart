import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

extension ScentLanguage on BuildContext {
  bool get english =>
      dependOnInheritedWidgetOfExactType<ScentLocale>()?.isEnglish ?? false;
  String t(String pt, String en) => english ? en : pt;
}

class Preferences extends ChangeNotifier {
  String language = 'pt', mode = 'night', motion = 'system';
  late final _prefs = SharedPreferencesAsync();
  bool persistent = false;
  Future<void> load() async {
    persistent = true;
    motion = await _prefs.getString('scent.motion') ?? 'system';
    language = await _prefs.getString('scent.language') ?? 'system';
    mode = await _prefs.getString('scent.theme') ?? 'system';
    notifyListeners();
  }

  Future<void> update({String? lang, String? theme, String? movement}) async {
    if (movement != null) motion = movement;
    if (lang != null) language = lang;
    if (theme != null) mode = theme;
    notifyListeners();
    if (!persistent) return;
    if (movement != null) await _prefs.setString("scent.motion", movement);
    if (lang != null) await _prefs.setString('scent.language', lang);
    if (theme != null) await _prefs.setString('scent.theme', theme);
  }
}

class ScentLocale extends InheritedWidget {
  const ScentLocale({super.key, required this.isEnglish, required super.child});
  final bool isEnglish;
  @override
  bool updateShouldNotify(ScentLocale old) => isEnglish != old.isEnglish;
}

String facetLabel(BuildContext c, String text) => c.t(
  text,
  const {
        'Nicho': 'Niche',
        'Casa histórica': 'Heritage house',
        'Artesanal': 'Artisan',
        'Perfumaria árabe': 'Arabian perfumery',
        'Por classificar': 'Unclassified',
        'Origem por confirmar': 'Unknown origin',
        'Itália': 'Italy',
        'Estados Unidos': 'United States',
        'Emirados Árabes Unidos': 'United Arab Emirates',
        'Índia': 'India',
        'França': 'France',
        'Suécia': 'Sweden',
        'Suíça': 'Switzerland',
        'Países Baixos': 'Netherlands',
        'Arábia Saudita': 'Saudi Arabia',
        'Alemanha': 'Germany',
        'Turquia': 'Türkiye',
        'Espanha': 'Spain',
        'Líbano': 'Lebanon',
        'Omã': 'Oman',
        'Canadá': 'Canada',
        'Reino Unido': 'United Kingdom',
        'Japão': 'Japan',
      }[text] ??
      text,
);
