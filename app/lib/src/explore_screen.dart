import 'package:material_ui/material_ui.dart';

import 'catalog_search.dart';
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
  });

  final OfflineCatalogue catalogue;
  final CatalogueState catalogueState;
  final VoidCallback onRetry;
  final ValueChanged<Fragrance> onOpen;
  final Map<String, Set<String>> saved;
  final String? selected;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

enum _Filter { brand, segment, origin }

class _ExploreScreenState extends State<ExploreScreen> {
  final _query = TextEditingController();
  final _scroll = ScrollController();
  CatalogueFilters _filters = noCatalogueFilters;
  bool _withPhoto = false;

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
          _Filter.brand => 'Todas as marcas',
          _Filter.segment => 'Todos os segmentos',
          _Filter.origin => 'Todas as origens e tradições',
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
    });
    _resetOffset();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final catalogue = widget.catalogue;
    final matches = catalogue.search(_query.text, filters: _filters);
    final results = _withPhoto
        ? matches
              .where((item) => item.photo != null && item.assetId == null)
              .toList()
        : matches;
    final brand = catalogue.brands
        .where((item) => item.id == _filters.brand)
        .firstOrNull;
    final active = _filters != noCatalogueFilters || _withPhoto;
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
                      'CATÁLOGO LOCAL',
                      style: indexLabel(palette.accent),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fontes e licença do catálogo',
                    onPressed: () => showScentCueDialog<void>(
                      context: context,
                      builder: (dialog) => AlertDialog(
                        title: const Text('Fontes do catálogo'),
                        content: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (catalogue.version != null) ...[
                                Text(
                                  'Versão ${catalogue.version} · ${catalogueCount(catalogue.perfumes.length)} fichas',
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Dados de Scento (CC BY 4.0) e Openfume (ODbL 1.0). As fotografias têm créditos e licenças nas fichas que as apresentam.',
                                ),
                                const SizedBox(height: 8),
                                const SelectableText(
                                  'https://www.scento.com/perfume-database\nhttps://stanczykwyatt.github.io/openfume/sources/',
                                ),
                              ] else
                                const Text(
                                  'Seleção local com fichas dos estudos de frascos e referências das marcas.',
                                ),
                              const SizedBox(height: 12),
                              const Text(
                                'A coleção e os desejos são guardados à parte, neste dispositivo.',
                              ),
                            ],
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialog),
                            child: const Text('Fechar'),
                          ),
                        ],
                      ),
                    ),
                    icon: const Icon(Icons.info_outline, size: 19),
                  ),
                ],
              ),
              Text('Explorar', style: editorial(palette.ink, 54)),
              const SizedBox(height: 10),
              Text(
                catalogue.version == null
                    ? 'Pesquisa por nome ou marca e guarda os perfumes que te interessam.'
                    : '${catalogueCount(catalogue.perfumes.length)} perfumes · ${catalogueCount(catalogue.brands.length)} marcas · offline',
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 19),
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
                runSpacing: 0,
                children: [
                  _FacetChip(
                    label: brand?.label ?? 'Marcas A–Z',
                    active: brand != null,
                    icon: Icons.sort_by_alpha,
                    pick: () => _pick(
                      _Filter.brand,
                      'Marcas A–Z',
                      _filters.brand,
                      catalogue.brands,
                    ),
                  ),
                  _FacetChip(
                    label: _filters.segment ?? 'Segmento',
                    active: _filters.segment != null,
                    icon: Icons.tune,
                    segment: ScentSegment.fromLabel(_filters.segment),
                    pick: () => _pick(
                      _Filter.segment,
                      'Segmento',
                      _filters.segment,
                      catalogue.segmentOptions,
                    ),
                  ),
                  _FacetChip(
                    label: _filters.origin ?? 'Origem ou tradição',
                    active: _filters.origin != null,
                    icon: Icons.public,
                    segment: ScentSegment.fromLabel(_filters.origin),
                    pick: () => _pick(
                      _Filter.origin,
                      'Origem ou tradição',
                      _filters.origin,
                      catalogue.originOptions,
                    ),
                  ),
                  if (widget.catalogueState == CatalogueState.ready)
                    _FacetChip(
                      label: 'Com fotografia',
                      active: _withPhoto,
                      icon: Icons.photo_outlined,
                      pick: () {
                        setState(() => _withPhoto = !_withPhoto);
                        _resetOffset();
                      },
                    ),
                  if (active)
                    TextButton(
                      onPressed: _clearFilters,
                      child: const Text('Limpar filtros'),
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
                          fetching ? 'A abrir o catálogo offline…' : 'O catálogo completo não abriu. A seleção local está disponível.',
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
                      child: const Text('Voltar a abrir o catálogo'),
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  results.length == 1
                      ? '1 RESULTADO'
                      : '${catalogueCount(results.length)} RESULTADOS',
                  style: indexLabel(palette.accent),
                ),
              ),
              if (results.isEmpty) ...[
                const SizedBox(height: 12),
                ScentCueNotice(
                  message: active
                      ? 'Não encontrámos perfumes com estes filtros.'
                      : 'Não encontrámos perfumes com essa pesquisa.',
                ),
              ],
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 25),
          sliver: SliverList.builder(
            itemCount: results.length,
            itemBuilder: (context, index) {
              final perfume = results[index];
              final isSelected = widget.selected == perfume.id;
              final tags = [
                ...?widget.saved[perfume.id],
                if (isSelected) 'Selecionado',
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
    avatar: active ? null : Icon(icon, size: 16),
    selected: active,
    label: segment == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              ScentSegmentShape(segment!, size: 12),
              Text(label),
            ],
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
                      tooltip: 'Fechar filtros',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                if (widget.search) ...[
                  const SizedBox(height: 7),
                  ScentCueSearchField(
                    controller: _query,
                    label: 'Pesquisar marcas',
                    onChanged: (_) {
                      setState(() {});
                      if (_scroll.hasClients) _scroll.jumpTo(0);
                    },
                  ),
                ],
                const SizedBox(height: 6),
                ListTile(
                  title: Text(widget.allLabel),
                  subtitle: const Text('Totais do catálogo offline'),
                  selected: widget.selected == null,
                  trailing: widget.selected == null
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.pop(context, (id: null as String?)),
                ),
                Divider(height: 1, color: palette.line),
                Expanded(
                  child: options.isEmpty
                      ? const Center(child: Text('Não encontrámos marcas.'))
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
                                  ? Text(option.label)
                                  : Row(
                                      spacing: 8,
                                      children: [
                                        ScentSegmentShape(segment, size: 14),
                                        Flexible(child: Text(option.label)),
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
