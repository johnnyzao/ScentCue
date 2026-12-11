import 'locale.dart';
import 'atelier.dart';
import 'note_names.dart';

import 'package:material_ui/material_ui.dart';

import 'catalog_search.dart';
import 'bottle_photo.dart';
import 'editorial_gallery.dart';
import 'components/controls.dart';
import 'components/surfaces.dart';
import 'fragrance.dart';
import 'offline_catalogue.dart';
import 'scent_marks.dart';
import 'steel_theme.dart';

enum CatalogueState { loading, ready, fallback }

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({
    super.key,
    required this.catalogue,
    required this.catalogueState,
    required this.onRetry,
    required this.onOpen,
    required this.saved,
    this.selected,
    this.onManual,
  });

  final OfflineCatalogue catalogue;
  final CatalogueState catalogueState;
  final VoidCallback onRetry;
  final ValueChanged<Fragrance> onOpen;
  final Map<String, Set<String>> saved;
  final String? selected;
  final ValueChanged<String>? onManual;

  @override
  State<ExploreScreen> createState() => ExploreScreenState();
}

enum _Filter { brand, segment, origin }

class ExploreScreenState extends State<ExploreScreen> {
  final _query = TextEditingController();
  final _scroll = ScrollController();
  CatalogueFilters _filters = noCatalogueFilters;
  bool _withPhoto = false, _personal = false;
  final _include = <String>{}, _avoid = <String>{};
  void browseNote(String note) {
    _query.clear();
    _clearFilters();
    setState(() => _include.add(note));
  }

  Future<void> _notes() async {
    final chosen = {..._include}, excluded = {..._avoid};
    var query = '';
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => StatefulBuilder(
        builder: (c, update) {
          final names =
              englishNotes.keys
                  .where(
                    (v) =>
                        catalogueKey('$v ${englishNotes[v]}')
                            .contains(catalogueKey(query)),
                  )
                  .toList()
                ..sort(
                  (a, b) =>
                      noteName(a, c.english).compareTo(noteName(b, c.english)),
                );
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.viewInsetsOf(c).bottom + 12,
              ),
              child: Column(
                children: [
                  Text(
                    c.t('Combinar notas', 'Combine notes'),
                    style: editorial(SteelPalette.of(c).ink, 30),
                  ),
                  Text(
                    c.t(
                      'Filtra pelas notas documentadas. A lista pode estar incompleta.',
                      'Filters use documented notes. Lists may be incomplete.',
                    ),
                  ),
                  TextField(
                    decoration: InputDecoration(
                      labelText: c.t('Pesquisar notas', 'Find notes'),
                    ),
                    onChanged: (v) => update(() => query = v),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: names.length,
                      itemBuilder: (c, i) {
                        final name = names[i];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(noteName(name, c.english)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final set in [chosen, excluded])
                                IconButton(
                                  isSelected: set.contains(name),
                                  tooltip: set == chosen
                                      ? c.t('Incluir', 'Include')
                                      : c.t('Evitar', 'Avoid'),
                                  icon: Icon(
                                    set == chosen
                                        ? Icons.add_circle_outline
                                        : Icons.remove_circle_outline,
                                  ),
                                  selectedIcon: Icon(
                                    set == chosen
                                        ? Icons.check_circle
                                        : Icons.cancel,
                                  ),
                                  onPressed: () => update(() {
                                    if (!set.remove(name)) {
                                      chosen.remove(name);
                                      excluded.remove(name);
                                      set.add(name);
                                    }
                                  }),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(
                      '${c.t('Aplicar', 'Apply')} · ${chosen.length} / −${excluded.length}',
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (ok == true && mounted) {
      setState(() {
        _include
          ..clear()
          ..addAll(chosen);
        _avoid
          ..clear()
          ..addAll(excluded);
      });
      _resetOffset();
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _pick(
    _Filter kind,
    String title,
    String? selected,
    List<CatalogueFacet> options,
  ) async {
    FocusScope.of(context).unfocus();
    final choice = await showScentCueSheet<({String? id})>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 470),
      builder: (context) => _CataloguePicker(
        title: title,
        allLabel: switch (kind) {
          _Filter.brand => context.t('Todas as marcas', 'All brands'),
          _Filter.segment => context.t('Todos os segmentos', 'All segments'),
          _Filter.origin => context.t(
            'Todas as origens e tradições',
            'All origins and traditions',
          ),
        },
        options: options,
        selected: selected,
        search: kind == _Filter.brand,
        showSegmentMarks: kind == _Filter.segment || kind == _Filter.origin,
      ),
    );
    if (!mounted || choice == null) return;
    setState(
      () => _filters = (
        brand: kind == _Filter.brand ? choice.id : _filters.brand,
        segment: kind == _Filter.segment ? choice.id : _filters.segment,
        origin: kind == _Filter.origin ? choice.id : _filters.origin,
      ),
    );
    _resetOffset();
  }

  void _resetOffset() {
    if (_scroll.hasClients && _scroll.offset > 0) _scroll.jumpTo(0);
  }

  void _clearFilters() {
    setState(() {
      _filters = noCatalogueFilters;
      _withPhoto = false;
      _personal = false;
      _include.clear();
      _avoid.clear();
    });
    _resetOffset();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final catalogue = widget.catalogue;
    final matches = catalogue
        .search(
          _query.text,
          filters: _filters,
          include: _include,
          avoid: _avoid,
        )
        .where((e) => !_personal || widget.saved.containsKey(e.id))
        .toList();
    final filtered = _withPhoto
        ? matches
              .where((item) => item.photo != null && item.assetId == null)
              .toList()
        : matches;
    // Browse the photographic collection first. Text searches preserve
    // relevance and every edition remains accessible without a photograph.
    final featureOrder = {
      cocoId,
      coolWaterId,
      ckOneId,
      millionId,
      ...coverIds,
      'openfume-lattafa-khamrah',
    };
    final results = _query.text.trim().isNotEmpty
        ? filtered
        : [
            for (final id in featureOrder)
              ...filtered.where(
                (f) =>
                    f.id == id && f.photo?.depiction == PhotoDepiction.bottle,
              ),
            ...filtered.where(
              (f) =>
                  f.photo?.depiction == PhotoDepiction.bottle &&
                  !featureOrder.contains(f.id),
            ),
            ...filtered.where(
              (f) => f.photo?.depiction == PhotoDepiction.packaging,
            ),
            ...filtered.where((f) => f.photo == null),
          ];
    final portraits = _query.text.trim().isEmpty
        ? results
              .takeWhile((f) => f.photo?.depiction == PhotoDepiction.bottle)
              .length
        : 0;
    final brand = catalogue.brands
        .where((item) => item.id == _filters.brand)
        .firstOrNull;
    final active =
        _filters != noCatalogueFilters ||
        _withPhoto ||
        _personal ||
        _include.isNotEmpty ||
        _avoid.isNotEmpty;
    final fetching = widget.catalogueState == CatalogueState.loading;
    final fallback = widget.catalogueState == CatalogueState.fallback;
    return CustomScrollView(
      controller: _scroll,
      key: const PageStorageKey('explore'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 23, 22, 8),
          sliver: SliverList.list(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.t('Explorar', 'Explore'),
                      style: editorial(
                        palette.ink,
                        40,
                      ).copyWith(fontStyle: FontStyle.italic),
                    ),
                  ),
                  IconButton(
                    tooltip: context.t(
                      'Fontes e licença do catálogo',
                      'Catalogue sources and licence',
                    ),
                    onPressed: () => showScentCueDialog<void>(
                      context: context,
                      builder: (dialog) => AlertDialog(
                        title: Text(
                          context.t('Fontes do catálogo', 'Catalogue sources'),
                        ),
                        content: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (catalogue.version != null) ...[
                                Text(
                                  context.t(
                                    'Versão ${catalogue.version} · ${catalogueCount(catalogue.perfumes.length)} fichas',
                                    'Version ${catalogue.version} · ${catalogueCount(catalogue.perfumes.length)} entries',
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  context.t(
                                    'Dados de Scento (CC BY 4.0) e Openfume (ODbL 1.0). As fotografias têm créditos e licenças nas fichas que as apresentam.',
                                    'Data from Scento (CC BY 4.0) and Openfume (ODbL 1.0). See each fragrance for photo credits and licences.',
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const SelectableText(
                                  'https://www.scento.com/perfume-database\nhttps://stanczykwyatt.github.io/openfume/sources/',
                                ),
                              ] else
                                Text(
                                  context.t(
                                    'Seleção local com fichas dos estudos de frascos e referências das marcas.',
                                    'Local selection of bottle studies and brand references.',
                                  ),
                                ),
                              const SizedBox(height: 12),
                              Text(
                                context.t(
                                  'A coleção e os desejos são guardados à parte, neste dispositivo.',
                                  'Your collection and wishlist are stored separately on this device.',
                                ),
                              ),
                            ],
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialog),
                            child: Text(context.t('Fechar', 'Close')),
                          ),
                        ],
                      ),
                    ),
                    icon: const Icon(Icons.info_outline, size: 19),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              CatalogSearchField(
                controller: _query,
                onChanged: (_) {
                  setState(() {});
                  _resetOffset();
                },
              ),
              const SizedBox(height: 11),
              Wrap(
                spacing: 7,
                runSpacing: 6,
                children: [
                  _FacetChip(
                    label:
                        brand?.label ?? context.t('Marcas A–Z', 'Brands A–Z'),
                    active: brand != null,
                    icon: Icons.sort_by_alpha,
                    pick: () => _pick(
                      _Filter.brand,
                      context.t('Marcas A–Z', 'Brands A–Z'),
                      _filters.brand,
                      catalogue.brands,
                    ),
                  ),
                  _FacetChip(
                    label: _filters.segment != null
                        ? facetLabel(context, _filters.segment!)
                        : context.t('Segmento', 'Segment'),
                    active: _filters.segment != null,
                    icon: Icons.tune,
                    segment: ScentSegment.fromLabel(_filters.segment),
                    pick: () => _pick(
                      _Filter.segment,
                      context.t('Segmento', 'Segment'),
                      _filters.segment,
                      catalogue.segmentOptions,
                    ),
                  ),
                  _FacetChip(
                    label: _filters.origin != null
                        ? facetLabel(context, _filters.origin!)
                        : context.t(
                            'Origem ou tradição',
                            'Origin or tradition',
                          ),
                    active: _filters.origin != null,
                    icon: Icons.public,
                    segment: ScentSegment.fromLabel(_filters.origin),
                    pick: () => _pick(
                      _Filter.origin,
                      context.t('Origem ou tradição', 'Origin or tradition'),
                      _filters.origin,
                      catalogue.originOptions,
                    ),
                  ),
                  if (widget.catalogueState == CatalogueState.ready)
                    _FacetChip(
                      label: context.t('Com fotografia', 'With photo'),
                      active: _withPhoto,
                      icon: Icons.photo_outlined,
                      pick: () {
                        setState(() => _withPhoto = !_withPhoto);
                        _resetOffset();
                      },
                    ),
                  _FacetChip(
                    label:
                        (_include.length == 1 && _avoid.isEmpty
                            ? noteName(_include.single, context.english)
                            : context.t('Notas', 'Notes')) +
                        (_include.length <= 1 && _avoid.isEmpty
                            ? ''
                            : ' · +${_include.length} −${_avoid.length}'),
                    active: _include.isNotEmpty || _avoid.isNotEmpty,
                    icon: Icons.spa_outlined,
                    pick: _notes,
                  ),
                  if (widget.saved.isNotEmpty)
                    _FacetChip(
                      label: context.t('Os meus', 'Saved'),
                      active: _personal,
                      icon: Icons.bookmark_border,
                      pick: () {
                        setState(() => _personal = !_personal);
                        _resetOffset();
                      },
                    ),
                  if (active)
                    TextButton(
                      onPressed: _clearFilters,
                      child: Text(context.t('Limpar filtros', 'Clear filters')),
                    ),
                ],
              ),
              if (fetching || fallback) ...[
                const SizedBox(height: 7),
                Semantics(
                  liveRegion: true,
                  child: Row(
                    spacing: 8,
                    children: [
                      // The local selection stays usable while the full
                      // catalogue opens; only this line marks the wait.
                      if (fetching) const ScentCueWaitIndicator(size: 13),
                      Expanded(
                        child: Text(
                          fetching
                              ? context.t(
                                  'A abrir o catálogo offline…',
                                  'Opening offline catalogue…',
                                )
                              : context.t(
                                  'O catálogo completo não abriu. A seleção local está disponível.',
                                  'Could not open the full catalogue. The local selection is available.',
                                ),
                          style: TextStyle(color: palette.muted, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                if (fallback)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: widget.onRetry,
                      child: Text(
                        context.t(
                          'Voltar a abrir o catálogo',
                          'Reopen catalogue',
                        ),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  results.length == 1
                      ? context.t('1 RESULTADO', '1 RESULT')
                      : context.t(
                          '${catalogueCount(results.length)} RESULTADOS',
                          '${catalogueCount(results.length)} RESULTS',
                        ),
                  style: indexLabel(palette.accent),
                ),
              ),
              if (results.isEmpty) ...[
                if (widget.onManual != null && _query.text.trim().isNotEmpty)
                  TextButton.icon(
                    icon: const Icon(Icons.add),
                    label: Text(
                      context.t('Criar entrada manual', 'Add manually'),
                    ),
                    onPressed: () => widget.onManual!(_query.text.trim()),
                  ),
                const SizedBox(height: 12),
                ScentCueNotice(
                  message: active
                      ? context.t(
                          'Não encontrámos perfumes com estes filtros.',
                          'No fragrances match these filters.',
                        )
                      : context.t(
                          'Não encontrámos perfumes com essa pesquisa.',
                          'No fragrances match this search.',
                        ),
                ),
              ],
            ],
          ),
        ),
        if (portraits > 0)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            sliver: SliverList.builder(
              itemCount: (portraits + 1) ~/ 2,
              itemBuilder: (context, row) => Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Row(
                  spacing: 18,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final f in results.getRange(
                      row * 2,
                      (row * 2 + 2).clamp(0, portraits),
                    ))
                      Expanded(
                        child: Semantics(
                          selected: widget.selected == f.id,
                          button: true,
                          child: InkWell(
                            onTap: () => widget.onOpen(f),
                            child: Column(
                              children: [
                                AspectRatio(
                                  aspectRatio: .88,
                                  child: PerfumeArch(f, tag: 'catalog-${f.id}'),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  f.house.toUpperCase(),
                                  style: indexLabel(palette.accent)
                                      .copyWith(letterSpacing: 1.25),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  campaignName(f),
                                  style: editorial(palette.ink, 21),
                                  textAlign: TextAlign.center,
                                ),
                                if (f.concentration.isNotEmpty)
                                  Text(
                                    f.concentration,
                                    style: TextStyle(
                                      color: palette.muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                if (widget.saved.containsKey(f.id))
                                  Text(
                                    widget.saved[f.id]!.join(' · '),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: palette.accent,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (row * 2 + 1 == portraits) const Spacer(),
                  ],
                ),
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 25),
          sliver: SliverList.builder(
            itemCount: results.length - portraits,
            itemBuilder: (context, index) {
              final perfume = results[index + portraits];
              final isSelected = widget.selected == perfume.id;
              final tags = [
                ...?widget.saved[perfume.id],
                if (isSelected) context.t('Selecionado', 'Selected'),
              ];
              return Column(
                key: ValueKey(perfume.id),
                children: [
                  Divider(height: 1, color: palette.line),
                  Semantics(
                    selected: isSelected,
                    child: CatalogTile(
                      fragrance: perfume,
                      heroTag: 'catalog-${perfume.id}',
                      status: tags.isEmpty ? null : tags.join(' · '),
                      onTap: () => widget.onOpen(perfume),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FacetChip extends StatelessWidget {
  const _FacetChip({
    required this.label,
    required this.active,
    required this.icon,
    required this.pick,
    this.segment,
  });
  final String label;
  final bool active;
  final IconData icon;
  final VoidCallback pick;
  final ScentSegment? segment;

  @override
  Widget build(BuildContext context) => FilterChip(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    side: BorderSide(
      color: active
          ? SteelPalette.of(context).accent
          : SteelPalette.of(context).line,
    ),
    backgroundColor: SteelPalette.of(context).canvas,
    selectedColor: SteelPalette.of(context).stage,
    labelStyle: TextStyle(
      fontSize: 12,
      color: SteelPalette.of(context).ink,
      fontWeight: FontWeight.w600,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 3),
    avatar: active ? null : Icon(icon, size: 15),
    selected: active,
    label: segment == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [ScentSegmentShape(segment!, size: 12), Text(label)],
          ),
    onSelected: (_) => pick(),
  );
}

class _CataloguePicker extends StatefulWidget {
  const _CataloguePicker({
    required this.title,
    required this.allLabel,
    required this.options,
    required this.selected,
    required this.search,
    this.showSegmentMarks = false,
  });
  final String title, allLabel;
  final List<CatalogueFacet> options;
  final String? selected;
  final bool search, showSegmentMarks;

  @override
  State<_CataloguePicker> createState() => _CataloguePickerState();
}

class _CataloguePickerState extends State<_CataloguePicker> {
  final _query = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final query = catalogueKey(_query.text);
    final options = widget.options
        .where((item) => catalogueKey(item.label).contains(query))
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: .82,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(19, 10, 19, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: editorial(palette.ink, 30),
                      ),
                    ),
                    IconButton(
                      tooltip: context.t('Fechar filtros', 'Close filters'),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                if (widget.search) ...[
                  const SizedBox(height: 7),
                  ScentCueSearchField(
                    controller: _query,
                    clearLabel: context.t('Limpar pesquisa', 'Clear search'),
                    label: context.t('Pesquisar marcas', 'Search brands'),
                    onChanged: (_) {
                      setState(() {});
                      if (_scroll.hasClients) _scroll.jumpTo(0);
                    },
                  ),
                ],
                const SizedBox(height: 6),
                ListTile(
                  title: Text(widget.allLabel),
                  subtitle: Text(
                    context.t(
                      'Totais do catálogo offline',
                      'Offline catalogue totals',
                    ),
                  ),
                  selected: widget.selected == null,
                  trailing: widget.selected == null
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.pop(context, (id: null as String?)),
                ),
                Divider(height: 1, color: palette.line),
                Expanded(
                  child: options.isEmpty
                      ? Center(
                          child: Text(
                            context.t(
                              'Não encontrámos marcas.',
                              'No brands found.',
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scroll,
                          itemCount: options.length,
                          itemBuilder: (context, index) {
                            final option = options[index];
                            final selected = widget.selected == option.id;
                            final segment = widget.showSegmentMarks
                                ? ScentSegment.fromLabel(option.label)
                                : null;
                            return ListTile(
                              title: segment == null
                                  ? Text(facetLabel(context, option.label))
                                  : Row(
                                      spacing: 8,
                                      children: [
                                        ScentSegmentShape(segment, size: 14),
                                        Flexible(
                                          child: Text(
                                            facetLabel(context, option.label),
                                          ),
                                        ),
                                      ],
                                    ),
                              subtitle: Text(
                                option.count == 1
                                    ? '1 perfume'
                                    : '${catalogueCount(option.count)} perfumes',
                              ),
                              trailing: selected
                                  ? const Icon(Icons.check)
                                  : null,
                              selected: selected,
                              onTap: () => Navigator.pop(context, (
                                id: option.id as String?,
                              )),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
