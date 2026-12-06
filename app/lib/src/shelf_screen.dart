import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'add_perfume.dart';
import 'bottle_detail.dart';
import 'brand.dart';
import 'collection_entry.dart';
import 'collection_loading.dart';
import 'collection_store.dart';
import 'components/surfaces.dart';
import 'explore_screen.dart';
import 'fragrance.dart';
import 'motion_cues.dart';
import 'navigation_motion.dart';
import 'offline_catalogue.dart';
import 'shelf_stage.dart';
import 'steel_theme.dart';

enum _Tab { shelf, explore, wishlist }

class ShelfScreen extends StatefulWidget {
  const ShelfScreen({
    super.key,
    required this.onToggleTheme,
    required this.store,
    this.catalogue,
    this.openShowcase = false,
  });

  final VoidCallback onToggleTheme;
  final CollectionStore store;
  final OfflineCatalogue? catalogue;
  final bool openShowcase;

  @override
  State<ShelfScreen> createState() => _ShelfScreenState();
}

class _ShelfScreenState extends State<ShelfScreen>
    with SingleTickerProviderStateMixin {
  final _revealKey = GlobalKey();
  final _selectedEntries = <Destination, String>{};
  late final _motion = ScentCueTabMotion(this);
  var _tab = _Tab.shelf;
  String? _selectedCatalog, _revealId, _arrivalId;
  var _arrivalSequence = 0;
  List<CollectionEntry>? _entries;
  bool _readError = false, _openedShowcase = false;
  late final _catalogue = ValueNotifier(
    widget.catalogue ?? OfflineCatalogue.basic,
  );
  late CatalogueState _catalogueState = widget.catalogue == null
      ? CatalogueState.loading
      : CatalogueState.ready;

  @override
  void initState() {
    super.initState();
    _load();
    if (widget.catalogue == null) _loadCatalogue();
  }

  @override
  void dispose() {
    _motion.dispose();
    _catalogue.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_readError) setState(() => _readError = false);
    try {
      final entries = await widget.store.load();
      if (!mounted) return;
      final resolved = _resolve(entries);
      setState(() => _entries = resolved);
      if (widget.openShowcase && !_openedShowcase) {
        _openedShowcase = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          for (final entry in resolved) {
            if (entry.catalogId == 'armaf' &&
                entry.destination == Destination.collection) {
              _openDetail(entry: entry);
              return;
            }
          }
          _openDetail(
            fragrance: _catalogue.value.byId['armaf'] ?? localFragrances.first,
          );
        });
      }
    } catch (_) {
      if (mounted) setState(() => _readError = true);
    }
  }

  List<CollectionEntry> _resolve(List<CollectionEntry> entries) => [
    for (final entry in entries)
      entry.resolve(_catalogue.value.byId[entry.catalogId]),
  ];

  Future<void> _loadCatalogue() async {
    if (_catalogueState == CatalogueState.fallback) {
      setState(() => _catalogueState = CatalogueState.loading);
    }
    try {
      final full = await OfflineCatalogue.load();
      if (!mounted) return;
      _catalogue.value = full;
      setState(() {
        _catalogueState = CatalogueState.ready;
        if (_entries != null) _entries = _resolve(_entries!);
      });
    } catch (_) {
      if (mounted) setState(() => _catalogueState = CatalogueState.fallback);
    }
  }

  void _switch(_Tab value) {
    if (value == _tab) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _selectTab(value));
  }

  void _selectTab(_Tab value) {
    _motion.select(value.index);
    _tab = value;
  }

  Future<void> _openDetail({
    CollectionEntry? entry,
    Fragrance? fragrance,
  }) async {
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final palette = SteelPalette.of(context);
    final tag = entry?.id ?? 'catalog-${fragrance!.id}';
    final label = switch (_tab) {
      _Tab.shelf => 'Voltar à Prateleira',
      _Tab.explore => 'Voltar a Explorar',
      _Tab.wishlist => 'Voltar a Desejos',
    };
    setState(() {
      if (entry != null) {
        _selectedEntries[entry.destination] = entry.id;
      } else {
        _selectedCatalog = fragrance!.id;
      }
    });
    late final ScentCuePageRoute<void> route;
    route = ScentCuePageRoute<void>(
      transitionDuration: detailEntrance,
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, _, _) => Material(
        type: MaterialType.transparency,
        child: BottleDetail(
          entry: entry,
          fragrance: fragrance,
          heroTag: tag,
          returnLabel: label,
          onSave: fragrance == null
              ? null
              : () => _openAdd(fragrance: fragrance, detail: route),
          onMove: entry?.destination != Destination.wishlist
              ? null
              : () => _openAdd(move: entry, detail: route),
        ),
      ),
      transitionsBuilder: (_, animation, _, child) => ColoredBox(
        color: palette.canvas,
        child: FadeTransition(
          opacity: animation.drive(
            CurveTween(
              curve: const Interval(.03, .42, curve: Curves.easeOutCubic),
            ),
          ),
          child: child,
        ),
      ),
    );
    await Navigator.of(context).push(route);
  }

  Future<void> _openAdd({
    Fragrance? fragrance,
    CollectionEntry? move,
    TransitionRoute<void>? detail,
  }) async {
    if (_entries == null) return;
    final navigator = Navigator.of(context);
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final initial = move != null || _tab != _Tab.wishlist
        ? Destination.collection
        : Destination.wishlist;
    List<CollectionEntry>? stored;
    final route = ScentCueMaterialPageRoute<CollectionEntry>(
      builder: (context) => AddPerfumeScreen(
        catalogue: _catalogue,
        initialDestination: initial,
        initialFragrance: move?.fragrance ?? fragrance,
        move: move,
        onSave: (entry) async {
          final next = [
            for (final item in _entries!)
              if (item.id != entry.id) item,
            entry,
          ];
          await widget.store.save(next);
          stored = next;
        },
      ),
    );
    final entry = await navigator.push(route);
    if (entry == null || !mounted || stored == null) return;
    await route.completed;
    if (!mounted) return;
    if (detail != null && detail.isCurrent) {
      navigator.pop();
      await detail.completed;
      if (!mounted) return;
    }
    setState(() {
      _entries = _resolve(stored!);
      _selectedEntries[entry.destination] = entry.id;
      _revealId = entry.id;
      _arrivalId = null;
      _selectTab(
        entry.destination == Destination.collection
            ? _Tab.shelf
            : _Tab.wishlist,
      );
    });
    await WidgetsBinding.instance.endOfFrame;
    final target = _revealKey.currentContext;
    if (!mounted ||
        _revealId != entry.id ||
        target == null ||
        !target.mounted ||
        _revealId != entry.id) {
      return;
    }
    await Scrollable.ensureVisible(
      target,
      alignment: .66,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
    if (!mounted ||
        _tab !=
            (entry.destination == Destination.collection
                ? _Tab.shelf
                : _Tab.wishlist)) {
      return;
    }
    setState(() {
      _arrivalId = entry.id;
      _arrivalSequence++;
    });
    showScentCueConfirmation(
      context,
      '${entry.name} ${move == null ? 'guardado' : 'movido'} na ${entry.destination.place}.',
      width: MediaQuery.sizeOf(context).width.clamp(80, 470) - 30,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final entries = _entries;
    final all = entries ?? const <CollectionEntry>[];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: palette.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Color.lerp(palette.canvas, palette.ink, .06),
        bottomNavigationBar: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 470),
            child: ScentCueNavigationBar(
              motion: _motion,
              selectedIndex: _tab.index,
              onSelected: (index) => _switch(_Tab.values[index]),
            ),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 470),
            child: Material(
              color: palette.canvas,
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    _Masthead(
                      onToggle: widget.onToggleTheme,
                      onAdd: entries == null ? null : _openAdd,
                    ),
                    Expanded(
                      child: entries == null
                          ? _readError
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(22),
                                      child: ScentCueNotice(
                                        message: 'Não foi possível ler a coleção neste dispositivo.',
                                        error: true,
                                        action: TextButton(
                                          onPressed: _load,
                                          child: const Text('Tentar novamente'),
                                        ),
                                      ),
                                    ),
                                  )
                                : _pendingCollection()
                          : ClipRect(
                              child: AnimatedBuilder(
                                animation: _motion.clock,
                                child: IndexedStack(
                                  index: _tab.index,
                                  sizing: StackFit.expand,
                                  children: [
                                    _tabPane(
                                      _Tab.shelf,
                                      _shelf(Destination.collection, all),
                                    ),
                                    _tabPane(_Tab.explore, _explore(all)),
                                    _tabPane(
                                      _Tab.wishlist,
                                      _shelf(Destination.wishlist, all),
                                    ),
                                  ],
                                ),
                                builder: (context, child) =>
                                    Transform.translate(
                                      offset: _motion.panelOffset,
                                      child: Opacity(
                                        opacity: _motion.panelOpacity,
                                        child: child,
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
      ),
    );
  }

  Widget _tabPane(_Tab tab, Widget child) => HeroMode(
    enabled: _tab == tab,
    child: TickerMode(enabled: _tab == tab, child: child),
  );

  Widget _pendingCollection() {
    final palette = SteelPalette.of(context);
    final status = Semantics(
      liveRegion: true,
      child: Text('A abrir a coleção…', style: indexLabel(palette.accent)),
    );
    if (_tab == _Tab.explore) return Center(child: status);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 23, 22, 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ..._shelfHeading(palette, _tab == _Tab.shelf),
          _shelfMeta(palette, status, hasBottles: true, pending: true),
          const SizedBox(height: 9),
          const CollectionLoadingStage(),
        ],
      ),
    );
  }

  List<Widget> _shelfHeading(SteelPalette palette, bool collection) => [
    Text(
      collection ? 'A MINHA COLEÇÃO' : 'PARA EXPERIMENTAR',
      style: indexLabel(palette.accent),
    ),
    const SizedBox(height: 8),
    Text(
      collection ? 'Prateleira' : 'Desejos',
      style: editorial(palette.ink, 54),
    ),
    const SizedBox(height: 10),
    Text(
      collection
          ? 'Os perfumes que fazem parte da tua coleção.'
          : 'Os perfumes que queres descobrir ou trazer para a coleção.',
      style: TextStyle(color: palette.muted, fontSize: 13, height: 1.45),
    ),
    const SizedBox(height: 19),
  ];

  Widget _shelfMeta(
    SteelPalette palette,
    Widget label, {
    required bool hasBottles,
    bool pending = false,
  }) => Row(
    children: [
      Expanded(child: label),
      if (hasBottles)
        Flexible(
          child: Visibility.maintain(
            visible: !pending,
            child: ExcludeSemantics(
              excluding: pending,
              child: Text(
                'Toca num frasco para abrir',
                textAlign: TextAlign.end,
                style: TextStyle(color: palette.muted, fontSize: 11),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _shelf(Destination destination, List<CollectionEntry> all) {
    final palette = SteelPalette.of(context);
    final collection = destination == Destination.collection;
    final entries = all
        .where((entry) => entry.destination == destination)
        .toList();
    final count = entries.length;
    return SingleChildScrollView(
      key: PageStorageKey(destination),
      padding: const EdgeInsets.fromLTRB(22, 23, 22, 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ..._shelfHeading(palette, collection),
          _shelfMeta(
            palette,
            Text(
              count == 1
                  ? '01 PERFUME'
                  : '${count.toString().padLeft(2, '0')} PERFUMES',
              style: indexLabel(palette.accent),
            ),
            hasBottles: count > 0,
          ),
          const SizedBox(height: 9),
          if (count == 0)
            ScentCuePanel(
              child: Text(
                collection
                    ? 'Ainda não tens perfumes na coleção.'
                    : 'Ainda não tens perfumes nos desejos.',
              ),
            )
          else
            for (var start = 0; start < count; start += 2)
              Padding(
                padding: EdgeInsets.only(top: start == 0 ? 0 : 18),
                child: ShelfStage(
                  entries: entries.skip(start).take(2).toList(),
                  selected: _selectedEntries[destination],
                  row: start ~/ 2,
                  revealId: _revealId,
                  revealKey: _revealKey,
                  arrivalId: _arrivalId,
                  arrivalSequence: _arrivalSequence,
                  onOpen: (entry) => _openDetail(entry: entry),
                ),
              ),
        ],
      ),
    );
  }

  Widget _explore(List<CollectionEntry> all) {
    final saved = <String, Set<String>>{};
    for (final entry in all) {
      final id = entry.catalogId;
      if (id != null) (saved[id] ??= {}).add(entry.destination.label);
    }
    return ExploreScreen(
      catalogue: _catalogue.value,
      catalogueState: _catalogueState,
      onRetry: _loadCatalogue,
      saved: saved,
      selected: _selectedCatalog,
      onOpen: (perfume) => _openDetail(fragrance: perfume),
    );
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead({required this.onToggle, this.onAdd});
  final VoidCallback onToggle;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 5, 15, 5),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              scentCueName,
              style: editorial(palette.ink, 28),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Tooltip(
            message: 'Adicionar perfume',
            child: FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Adicionar'),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: palette.dark ? 'Mudar para Dia' : 'Mudar para Noite',
            onPressed: onToggle,
            icon: Icon(
              palette.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              size: 20,
              color: palette.accent,
            ),
          ),
        ],
      ),
    );
  }
}
