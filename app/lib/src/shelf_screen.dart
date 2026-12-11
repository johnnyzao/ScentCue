import 'dart:async';

import 'cloud.dart';
import 'locale.dart';
import 'wardrobe.dart';
import 'preferences_screen.dart';
import 'collection_tools.dart';
import 'prices.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'add_perfume.dart';
import 'bottle_detail.dart';
import 'brand.dart';
import 'editorial_gallery.dart';
import 'bottle_photo.dart';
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
    required this.prefs,
    this.cloud,
    this.catalogue,
    this.openShowcase = false,
  });

  final VoidCallback onToggleTheme;
  final CollectionStore store;
  final Preferences prefs;
  final Cloud? cloud;
  final OfflineCatalogue? catalogue;
  final bool openShowcase;

  @override
  State<ShelfScreen> createState() => _ShelfScreenState();
}

class _ShelfScreenState extends State<ShelfScreen>
    with SingleTickerProviderStateMixin {
  final _revealKey = GlobalKey();
  final _exploreKey = GlobalKey<ExploreScreenState>();
  final _selectedEntries = <Destination, String>{};
  late final _motion = ScentCueTabMotion(this);
  var _tab = _Tab.shelf;
  static const _reviewBuild =
      kIsWeb && bool.fromEnvironment('SCENT_MOTION_REVIEW');
  late final _review =
      _reviewBuild && Uri.base.queryParameters['motion'] == 'menu';
  bool _slow = false;
  Widget _transport() {
    final t = context.t;
    final clock = _motion.clock;
    return AnimatedBuilder(
      animation: clock,
      builder: (c, _) {
        final enabled =
            clock.duration != null && !MediaQuery.disableAnimationsOf(c);
        return Row(
          children: [
            IconButton(
              tooltip: t('Repetir', 'Replay'),
              onPressed: enabled ? () => clock.forward(from: 0) : null,
              icon: const Icon(Icons.replay),
            ),
            IconButton(
              tooltip: clock.isAnimating
                  ? t('Pausa', 'Pause')
                  : t('Reproduzir', 'Play'),
              onPressed: enabled
                  ? () {
                      if (clock.isAnimating) {
                        clock.stop();
                      } else {
                        clock.forward(from: clock.value == 1 ? 0 : clock.value);
                      }
                      setState(() {});
                    }
                  : null,
              icon: Icon(clock.isAnimating ? Icons.pause : Icons.play_arrow),
            ),
            Expanded(
              child: enabled
                  ? Slider(
                      value: clock.value,
                      onChanged: (v) => clock.value = v,
                      semanticFormatterCallback: (v) => '${(100 * v).round()}%',
                    )
                  : Text(
                      t('Escolhe um separador', 'Choose a tab'),
                      style: const TextStyle(fontSize: 12),
                    ),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _slow = !_slow;
                  if (clock.duration == null) return;
                  final playing = clock.isAnimating;
                  clock.duration = _slow
                      ? clock.duration! * 4
                      : clock.duration! ~/ 4;
                  if (playing) clock.forward();
                });
              },
              child: Text(_slow ? '0.25×' : '1×'),
            ),
          ],
        );
      },
    );
  }

  bool _compact = false, _writing = false;
  String _query = '', _occasion = '';
  int _rotation = 0;
  final _limits = {Destination.collection: 24, Destination.wishlist: 24};
  late final AppLifecycleListener _lifecycle;

  Timer? _timer;
  final _writingDone = ValueNotifier(0);
  void _changed() {
    if (!mounted) return;
    _writingDone.value++;
    setState(() {});
  }

  Future<void> _sync({bool auto = false}) async {
    final cloud = widget.cloud;
    if (cloud == null ||
        !cloud.account ||
        cloud.working ||
        _writing ||
        _entries == null) {
      return;
    }
    if (auto && !cloud.syncing) return;
    if (auto && ModalRoute.of(context)?.isCurrent != true) {
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 15), () => _sync(auto: true));
      return;
    }
    try {
      final rows = await cloud.sync(
        confirm: (local, remote, conflicts) async {
          if (!mounted || auto) return false;
          return confirmAction(
            context,
            context.t('Unir coleções?', 'Merge collections?'),
            context.t(
              '$local neste dispositivo e $remote na conta. $conflicts conflitos serão guardados no arquivo. A coleção local passa para esta conta. Ao sair, o dispositivo fica sem essa coleção.',
              '$local local and $remote in the account. $conflicts conflicts will be archived. The local collection moves to this account and is removed from this device on sign-out.',
            ),
          );
        },
      );
      if (mounted) {
        _entries = _resolve(rows);
        _changed();
      }
    } catch (_) {
      cloud.pending = true;
      if (!auto) rethrow;
      if (mounted && cloud.syncing) {
        _timer?.cancel();
        _timer = Timer(const Duration(minutes: 1), () => _sync(auto: true));
      }
    }
  }

  void _queue() {
    final c = widget.cloud;
    if (c == null || !c.syncing) return;
    c.pending = true;
    c.revision++;
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 3), () => _sync(auto: true));
  }

  Future<void> _persist(List<CollectionEntry> next) async {
    if (_writing || widget.cloud?.working == true) throw StateError('busy');
    _writing = true;
    try {
      await widget.store.save(next);
      _queue();
    } finally {
      _writing = false;
    }
  }

  Future<bool> _save(List<CollectionEntry> next) async {
    try {
      await _persist(next);
      if (!mounted) return false;
      _entries = _resolve(next);
      _changed();
      return true;
    } catch (_) {
      if (mounted) {
        notice(
          context,
          context.t(
            'Não foi possível guardar. Tenta novamente.',
            'Could not save. Try again.',
          ),
        );
      }
      return false;
    }
  }

  Future<bool> _change(CollectionEntry e) =>
      _save([for (final item in _entries!) item.id == e.id ? e : item]);
  Future<void> _wear(CollectionEntry e) async {
    if (_writing || !e.available) return;
    final id = newId();
    if (e.lastWear != null &&
        DateTime.now().difference(e.lastWear!).inSeconds.abs() < 3) {
      return;
    }
    if (await _change(
          e.change({
            'wears': {...e.wears, id: DateTime.now().toUtc().toIso8601String()},
          }),
        ) &&
        mounted) {
      notice(
        context,
        context.t('Uso registado', 'Wear logged'),
        undo: () {
          final current = _entries!.where((x) => x.id == e.id).firstOrNull;
          if (current != null) {
            _change(
              current.change({
                'wears': {...current.wears}..remove(id),
              }),
            );
          }
        },
      );
    }
  }

  Future<void> _settings() async {
    if (_entries == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PreferencesScreen(
          prefs: widget.prefs,
          cloud: widget.cloud,
          read: () => _entries!,
          save: _save,
          reload: _load,
          sync: () => _sync(),
          catalogue: _catalogue.value,
        ),
      ),
    );
    if (mounted) _changed();
  }

  Future<void> _diary() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => DiaryScreen(
          read: () => _entries!,
          change: _change,
          cloud: widget.cloud,
          events: _writingDone,
        ),
      ),
    );
  }

  Widget _tools(
    CollectionEntry? entry,
    Fragrance? f,
    TransitionRoute<void> route,
  ) => DetailTools(
    entry: entry,
    fragrance: f ?? entry?.fragrance,
    all: _entries!,
    catalogue: _catalogue.value,
    cloud: widget.cloud,
    onAction: (action) async {
      if (entry == null) return;
      if (action == 'edit') {
        await _openAdd(move: entry, edit: true, detail: route);
        return;
      }
      if (action == 'delete' &&
          !await confirmAction(
            context,
            context.t('Eliminar perfume?', 'Delete fragrance?'),
            context.t(
              'Também apaga as impressões e usos deste exemplar.',
              'This also deletes its notes and wear history.',
            ),
          )) {
        return;
      }
      if (!mounted) return;
      if (action == 'wear') {
        Navigator.pop(context);
        await _wear(entry);
        return;
      }
      final ok = action == 'delete'
          ? await _save(_entries!.where((x) => x.id != entry.id).toList())
          : await _change(entry.change({'archived': !entry.archived}));
      if (ok && mounted && route.isCurrent) Navigator.pop(context);
    },
    change: _change,
  );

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
    _lifecycle = AppLifecycleListener(
      onResume: () {
        widget.cloud?.refresh();
        _sync(auto: true);
      },
    );
    widget.cloud?.addListener(_refresh);
    widget.cloud?.eventId.addListener(_alert);
    _load();
    if (widget.catalogue == null) _loadCatalogue();
  }

  Future<void> _alert() async {
    final cloud = widget.cloud;
    final id = cloud?.eventId.value;
    if (id == null ||
        cloud == null ||
        cloud.user == null ||
        _catalogueState == CatalogueState.loading) {
      return;
    }
    cloud.eventId.value = null;
    try {
      final events = rows(await cloud.api.rpc('get_price_events'));
      final event = events.where((e) => e['id'] == id).firstOrNull;
      if (mounted) {
        openPrices(
          context,
          cloud,
          _catalogue.value,
          event: event,
          f: _catalogue.value.byId[event?['catalogId']],
        );
      }
    } catch (_) {
      if (mounted) {
        notice(
          context,
          context.t(
            'Consulta os alertas quando tiveres rede.',
            'Check alerts when online.',
          ),
        );
      }
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    widget.cloud?.removeListener(_refresh);
    widget.cloud?.eventId.removeListener(_alert);
    _timer?.cancel();
    _writingDone.dispose();
    _motion.dispose();
    _catalogue.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    if (_readError) setState(() => _readError = false);
    try {
      final entries = await widget.store.load();
      if (!mounted) return;
      final resolved = _resolve(entries);
      setState(() => _entries = resolved);
      if (widget.cloud?.syncing == true) {
        _timer = Timer(const Duration(seconds: 1), () => _sync(auto: true));
      }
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
      _alert();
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
    if (value == _tab) return;
    _motion.select(value.index);
    if (_review && _slow) {
      _motion.clock.duration = _motion.clock.duration! * 4;
      _motion.clock.forward(from: 0);
    }
    if (MediaQuery.disableAnimationsOf(context)) _motion.clock.value = 1;
    _tab = value;
  }

  Future<void> _openDetail({
    CollectionEntry? entry,
    Fragrance? fragrance,
    String? originTag,
  }) async {
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final palette = SteelPalette.of(context);
    final tag = originTag ?? entry?.id ?? 'catalog-${fragrance!.id}';
    final label = switch (_tab) {
      _Tab.shelf => context.t('Voltar à Prateleira', 'Back to shelf'),
      _Tab.explore => context.t('Voltar a Explorar', 'Back to Explore'),
      _Tab.wishlist => context.t('Voltar a Desejos', 'Back to wishlist'),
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
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : detailEntrance,
      reverseTransitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      pageBuilder: (context, _, _) => Material(
        type: MaterialType.transparency,
        child: ValueListenableBuilder<int>(
          valueListenable: _writingDone,
          builder: (c, _, child) {
            final current = entry == null
                ? null
                : (_entries!.where((item) => item.id == entry.id).firstOrNull ??
                      entry);
            return BottleDetail(
              entry: current,
              fragrance: fragrance,
              heroTag: tag,
              returnLabel: label,
              tools: _tools(current, fragrance, route),
              onSave: fragrance == null
                  ? null
                  : () => _openAdd(fragrance: fragrance, detail: route),
              onMove: current?.destination != Destination.wishlist
                  ? null
                  : () => _openAdd(move: current, detail: route),
            );
          },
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
    bool edit = false,
    String? manualName,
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
        initialDestination: edit ? move!.destination : initial,
        existing: _entries!,
        edit: edit,
        initialName: manualName,
        initialFragrance: move?.fragrance ?? fragrance,
        move: move,
        onSave: (entry) async {
          final next = [
            for (final item in _entries!)
              if (item.id != entry.id) item,
            entry,
          ];
          await _persist(next);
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
      _compact = false;
      _query = "";
      _selectedEntries[entry.destination] = entry.id;
      _revealId = entry.id;
      _arrivalId = null;
      _selectTab(
        entry.destination == Destination.collection
            ? _Tab.shelf
            : _Tab.wishlist,
      );
    });
    if (move != null &&
        !edit &&
        widget.cloud?.enabled == true &&
        Cloud.pricing) {
      unawaited(
        closeMatchingAlerts(widget.cloud!, move).catchError((Object error) {
          if (mounted) {
            notice(
              context,
              context.t(
                'Revê os alertas. Não foi possível encerrá-los.',
                'Review alerts. They could not be closed.',
              ),
            );
          }
        }),
      );
    }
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
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 250),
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
      context.t(
        '${entry.name} ${move == null ? 'guardado' : 'movido'} na ${entry.destination.place}.',
        '${entry.name} saved to ${entry.destination == Destination.collection ? "collection" : "wishlist"}.',
      ),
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_review) _transport(),
                ScentCueNavigationBar(
                  motion: _motion,
                  selectedIndex: _tab.index,
                  onSelected: (index) => _switch(_Tab.values[index]),
                ),
              ],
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
                      onSettings: _settings,
                      onAdd: entries == null ? null : _openAdd,
                    ),
                    Expanded(
                      child: entries == null
                          ? _readError
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(22),
                                      child: ScentCueNotice(
                                        message: context.t(
                                          'Não foi possível ler a coleção neste dispositivo.',
                                          'Could not read the collection on this device.',
                                        ),
                                        error: true,
                                        action: TextButton(
                                          onPressed: _load,
                                          child: Text(
                                            context.t(
                                              'Tentar novamente',
                                              'Try again',
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                : _pendingCollection()
                          : ClipRect(
                              child: Stack(
                                fit: StackFit.expand,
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

  Widget _tabPane(_Tab tab, Widget child) => TabCurtain(
    motion: _motion,
    index: tab.index,
    child: HeroMode(
      enabled: _tab == tab,
      child: TickerMode(enabled: _tab == tab, child: child),
    ),
  );

  Widget _pendingCollection() {
    final palette = SteelPalette.of(context);
    final status = Semantics(
      liveRegion: true,
      child: Text(
        context.t('A abrir a coleção…', 'Opening collection…'),
        style: indexLabel(palette.accent),
      ),
    );
    if (_tab == _Tab.explore) return Center(child: status);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 23, 22, 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ..._shelfHeading(palette, _tab == _Tab.shelf),
          const SizedBox(height: 48),
          _shelfMeta(palette, status, hasBottles: true, pending: true),
          const SizedBox(height: 9),
          const CollectionLoadingStage(),
        ],
      ),
    );
  }

  List<Widget> _shelfHeading(SteelPalette palette, bool collection) => [
    Text(
      collection
          ? context.t('Prateleira', 'Shelf')
          : context.t('Desejos', 'Wishlist'),
      style: editorial(palette.ink, 40).copyWith(fontStyle: FontStyle.italic),
    ),
    const SizedBox(height: 15),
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
                context.t('Toca num frasco para abrir', 'Tap a bottle to open'),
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
        .where((entry) => entry.destination == destination && !entry.archived)
        .toList();
    final count = entries.length;
    final limit = _limits[destination]!;
    if (count > limit && _revealId != null && entries.last.id == _revealId) {
      entries.insert(0, entries.removeLast());
    }
    final picks = rotation(entries, DateTime.now(), occasion: _occasion);
    final pick = picks.isEmpty ? null : picks[_rotation % picks.length];
    final t = context.t;
    final filtered = entries.where(
      (e) =>
          catalogueKey('${e.name} ${e.house} ${e.note} ${e.strength}')
              .contains(catalogueKey(_query)),
    );

    return SingleChildScrollView(
      key: PageStorageKey(destination),
      padding: count == 0
          ? const EdgeInsets.only(bottom: 25)
          : const EdgeInsets.fromLTRB(22, 23, 22, 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (count > 0) ..._shelfHeading(palette, collection),
          if (collection && pick != null)
            Today(
              entry: pick,
              swap: picks.length > 1 ? () => setState(() => _rotation++) : null,
              wear: () => _wear(pick),
              open: () =>
                  _openDetail(entry: pick, originTag: 'today-${pick.id}'),
              occasion: _occasion,
              choose: widget.cloud?.pro == true
                  ? () => chooseOccasion(
                      context,
                      entries,
                      (v) => setState(() {
                        _occasion = v;
                        _rotation = 0;
                      }),
                    )
                  : null,
            ),
          if (count > 0 || all.any((e) => e.archived))
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 4,
              children: [
                TextButton.icon(
                  icon: Icon(_compact ? Icons.shelves : Icons.list),
                  onPressed: () => setState(() {
                    _compact = !_compact;
                    _query = '';
                  }),
                  label: Text(
                    _compact ? t('Montra', 'Display') : t('Lista', 'List'),
                  ),
                ),
                if (collection)
                  TextButton.icon(
                    icon: const Icon(Icons.calendar_today_outlined, size: 17),
                    onPressed: _diary,
                    label: Text(t('Diário', 'Diary')),
                  ),
                if (all.any((e) => e.archived))
                  IconButton(
                    tooltip: t('Arquivo', 'Archive'),
                    onPressed: () => showArchive(context, all, _change),
                    icon: const Icon(Icons.inventory_2_outlined),
                  ),
                if (!collection &&
                    Cloud.pricing &&
                    widget.cloud?.enabled == true)
                  IconButton(
                    tooltip: t('Alertas', 'Alerts'),
                    onPressed: () =>
                        openPrices(context, widget.cloud!, _catalogue.value),
                    icon: const Icon(Icons.notifications_none),
                  ),
              ],
            ),
          if (count > 0)
            _shelfMeta(
              palette,
              Text(
                count == 1
                    ? '01 PERFUME'
                    : '${count.toString().padLeft(2, '0')} PERFUMES',
                style: indexLabel(palette.accent),
              ),
              hasBottles: entries.every((e) => e.example),
            ),
          if (count > 0) const SizedBox(height: 9),
          if (count == 0)
            EmptyShelf(
              catalogue: _catalogue.value,
              open: (f, tag) => _openDetail(fragrance: f, originTag: tag),
              collection: collection,
              add: _openAdd,
              explore: () => _switch(_Tab.explore),
              byNote: (note) {
                _exploreKey.currentState?.browseNote(note);
                _switch(_Tab.explore);
              },
            )
          else if (_compact) ...[
            TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                labelText: t('Pesquisar na lista', 'Search list'),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            if (filtered.isEmpty) Text(t('Sem resultados', 'No matches')),
            for (final e in filtered.take(limit))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: e.fragrance?.photo?.depiction == PhotoDepiction.bottle
                    ? Hero(
                        tag: e.id,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Image.asset(
                            e.fragrance!.photo!.asset,
                            width: 54,
                            height: 54,
                            fit: BoxFit.contain,
                          ),
                        ),
                      )
                    : null,
                title: Text(e.name, style: editorial(palette.ink, 22)),
                subtitle: Text(
                  [
                    e.house,
                    e.strength,
                    if (e.volume != null) '${e.volume} ml',
                    if (e.note.isNotEmpty) e.note,
                  ].where((x) => x.isNotEmpty).join(' · '),
                ),
                onTap: () => _openDetail(entry: e),
                trailing: e.available
                    ? IconButton(
                        tooltip: t('Usei hoje', 'Wore today'),
                        icon: const Icon(Icons.check_circle_outline),
                        onPressed: () => _wear(e),
                      )
                    : null,
              ),
          ] else
            for (var start = 0; start < count && start < limit; start += 2)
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
          if ((_compact ? filtered.length : count) > limit)
            TextButton(
              onPressed: () =>
                  setState(() => _limits[destination] = limit + 24),
              child: Text(t('Mostrar mais', 'Show more')),
            ),
        ],
      ),
    );
  }

  Widget _explore(List<CollectionEntry> all) {
    final saved = <String, Set<String>>{};
    for (final entry in all) {
      final id = entry.catalogId;
      if (id != null && !entry.archived) {
        (saved[id] ??= {}).add(personalLabel(context, entry));
      }
    }
    return ExploreScreen(
      key: _exploreKey,
      catalogue: _catalogue.value,
      catalogueState: _catalogueState,
      onRetry: _loadCatalogue,
      saved: saved,
      onManual: (name) => _openAdd(manualName: name),
      selected: _selectedCatalog,
      onOpen: (perfume) => _openDetail(fragrance: perfume),
    );
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead({
    required this.onToggle,
    required this.onSettings,
    this.onAdd,
  });
  final VoidCallback onToggle, onSettings;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.line, width: .7)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: context.t('Definições', 'Settings'),
            onPressed: onSettings,
            icon: Icon(Icons.tune_rounded, size: 22, color: palette.ink),
          ),
          IconButton(
            tooltip: palette.dark
                ? context.t('Mudar para Dia', 'Light mode')
                : context.t('Mudar para Noite', 'Dark mode'),
            onPressed: onToggle,
            icon: Icon(
              palette.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              size: 20,
              color: palette.ink,
            ),
          ),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    CustomPaint(
                      size: const Size.square(24),
                      painter: GlassMark(palette),
                    ),
                    Text(
                      scentCueName,
                      style: editorial(
                        palette.ink,
                        27,
                      ).copyWith(letterSpacing: .45),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: 96,
            child: Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: context.t('Adicionar perfume', 'Add fragrance'),
                onPressed: onAdd,
                icon: Icon(Icons.add, size: 27, color: palette.ink),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
