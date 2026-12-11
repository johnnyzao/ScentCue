import 'package:flutter/foundation.dart';

import 'src/locale.dart';
import 'src/cloud.dart';

import 'package:material_ui/material_ui.dart';

import 'src/brand.dart';
import 'src/collection_store.dart';
import 'src/offline_catalogue.dart';
import 'src/shelf_screen.dart';
import 'src/steel_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = Preferences();
  try {
    await prefs.load();
  } catch (_) {
    /* Recover with local defaults. */
  }
  final local = LocalCollection();
  final cloud = Cloud(local);
  await cloud.init();
  runApp(
    ValueListenableBuilder<int>(
      valueListenable: cloud.reset,
      builder: (_, epoch, _) => ScentCueApp(
        key: ValueKey(epoch),
        prefs: prefs,
        cloud: cloud,
        store: local.store,
      ),
    ),
  );
}

class ScentCueApp extends StatefulWidget {
  const ScentCueApp({
    super.key,
    this.store,
    this.catalogue,
    this.prefs,
    this.cloud,
  });

  final Preferences? prefs;
  final Cloud? cloud;
  final CollectionStore? store;
  final OfflineCatalogue? catalogue;

  @override
  State<ScentCueApp> createState() => _ScentCueAppState();
}

class _ScentCueAppState extends State<ScentCueApp> {
  late final prefs = widget.prefs ?? Preferences();
  late final CollectionStore _store = widget.store ?? LocalCollection().store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: prefs,
    builder: (context, _) => MaterialApp(
      title: scentCueName,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en'), Locale('pt', 'PT')],
      locale: prefs.language == 'system'
          ? null
          : prefs.language == 'pt'
          ? const Locale('pt', 'PT')
          : const Locale('en'),
      builder: (c, child) => ScentLocale(
        isEnglish: Localizations.localeOf(c).languageCode == 'en',
        child: MediaQuery(
          data: MediaQuery.of(c).copyWith(
            disableAnimations: switch (prefs.motion) {
              'full' => false,
              'reduced' => true,
              _ => MediaQuery.disableAnimationsOf(c),
            },
          ),
          child: child!,
        ),
      ),
      theme: SteelPalette.day.toTheme(),
      darkTheme: SteelPalette.night.toTheme(),
      themeMode: switch (prefs.mode) {
        'day' => ThemeMode.light,
        'night' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      home: Builder(
        builder: (c) => ShelfScreen(
          prefs: prefs,
          cloud: widget.cloud,
          store: _store,
          catalogue: widget.catalogue,
          openShowcase:
              (kDebugMode ||
                  const bool.fromEnvironment('SCENT_MOTION_REVIEW')) &&
              Uri.base.queryParameters['perfume'] == 'armaf',
          onToggleTheme: () =>
              prefs.update(theme: SteelPalette.of(c).dark ? 'day' : 'night'),
        ),
      ),
    ),
  );
}
