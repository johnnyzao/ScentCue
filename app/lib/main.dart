import 'package:material_ui/material_ui.dart';

import 'src/brand.dart';
import 'src/collection_store.dart';
import 'src/offline_catalogue.dart';
import 'src/shelf_screen.dart';
import 'src/steel_theme.dart';

void main() => runApp(const ScentCueApp());

class ScentCueApp extends StatefulWidget {
  const ScentCueApp({super.key, this.store, this.catalogue});

  final CollectionStore? store;
  final OfflineCatalogue? catalogue;

  @override
  State<ScentCueApp> createState() => _ScentCueAppState();
}

class _ScentCueAppState extends State<ScentCueApp> {
  var night = true;
  late final CollectionStore _store = widget.store ?? LocalCollection().store;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: scentCueName,
    debugShowCheckedModeBanner: false,
    theme: (night ? SteelPalette.night : SteelPalette.day).toTheme(),
    home: ShelfScreen(
      store: _store,
      catalogue: widget.catalogue,
      openShowcase: Uri.base.queryParameters['perfume'] == 'armaf',
      onToggleTheme: () => setState(() => night = !night),
    ),
  );
}
