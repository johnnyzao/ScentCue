import 'locale.dart';
import 'wardrobe.dart';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'catalog_search.dart';
import 'bottle_photo.dart';
import 'editorial_gallery.dart';
import 'collection_entry.dart';
import 'components/controls.dart';
import 'components/surfaces.dart';
import 'fragrance.dart';
import 'motion_cues.dart';
import 'offline_catalogue.dart';
import 'steel_theme.dart';

class AddPerfumeScreen extends StatefulWidget {
  const AddPerfumeScreen({
    super.key,
    required this.initialDestination,
    required this.onSave,
    required this.catalogue,
    this.initialFragrance,
    this.move,
    this.edit = false,
    this.initialName,
    this.existing = const [],
  });

  final Destination initialDestination;
  final Future<void> Function(CollectionEntry) onSave;
  final ValueListenable<OfflineCatalogue> catalogue;
  final Fragrance? initialFragrance;
  final CollectionEntry? move;
  final bool edit;
  final String? initialName;
  final List<CollectionEntry> existing;

  @override
  State<AddPerfumeScreen> createState() => _AddPerfumeScreenState();
}

class _AddPerfumeScreenState extends State<AddPerfumeScreen> {
  final _form = GlobalKey<FormState>();
  final _search = TextEditingController();
  final _name = TextEditingController();
  final _house = TextEditingController();
  final _volume = TextEditingController();
  final _scroll = ScrollController();
  late Destination _destination = widget.initialDestination;
  late Fragrance? _selected = widget.initialFragrance;
  bool _manual = false, _saving = false, _failed = false;
  bool get _moving => widget.move != null && !widget.edit;
  final _extra = <String, String>{};
  String _kind = 'bottle', _intent = 'try', _decision = '';
  bool _favorite = false;
  bool get _wishing => _destination == Destination.wishlist;
  Widget _field(
    String key,
    String pt,
    String en, {
    bool numeric = false,
    bool amount = false,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: TextFormField(
      key: ValueKey(key),
      initialValue: _extra[key],
      enabled: !_saving,
      maxLines: lines,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(labelText: context.t(pt, en)),
      onChanged: (v) => _extra[key] = v.trim(),
      validator: (v) {
        final value = v?.trim() ?? '';
        if (value.isEmpty) return null;
        if (amount && cents(value) == null) {
          return context.t('Indica um preço válido.', 'Enter a valid price.');
        }
        if (key == 'remaining' &&
            (ml(value) == null || ml(value)! > (ml(_volume.text) ?? 100000))) {
          return context.t(
            'Confirma o volume restante.',
            'Check remaining volume.',
          );
        }
        if (key == 'bought' &&
            (DateTime.tryParse(value) == null ||
                dayKey(DateTime.parse(value)) != value)) {
          return context.t('Data inválida.', 'Invalid date.');
        }
        return null;
      },
    ),
  );
  Widget _options() {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _field(
          _wishing ? 'targetCents' : 'priceCents',
          _wishing ? 'Preço-alvo (€)' : 'Preço pago (€)',
          _wishing ? 'Target price (€)' : 'Price paid (€)',
          numeric: true,
          amount: true,
        ),
        if (_manual) _field('manualStrength', 'Concentração', 'Concentration'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          children: [
            for (final option in {
              'bottle': t('Frasco', 'Bottle'),
              'sample': t('Amostra', 'Sample'),
              'decant': 'Decant',
            }.entries)
              ChoiceChip(
                label: Text(option.value),
                selected: _kind == option.key,
                onSelected: (_) => setState(() => _kind = option.key),
              ),
          ],
        ),
        if (_wishing)
          Wrap(
            spacing: 6,
            children: [
              for (final option in {
                'try': t('Experimentar', 'Try'),
                'tested': t('Testei', 'Tried'),
                'buy': t('Comprar', 'Buy'),
              }.entries)
                ChoiceChip(
                  label: Text(option.value),
                  selected: _intent == option.key,
                  onSelected: (_) => setState(() => _intent = option.key),
                ),
            ],
          ),
        _field('note', 'Impressão privada', 'Private notes', lines: 2),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(t('Mais detalhes', 'More details')),
          maintainState: true,
          children: [
            SwitchListTile(
              title: Text(t('Favorito', 'Favourite')),
              value: _favorite,
              onChanged: (v) => setState(() => _favorite = v),
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final option in {
                  'yes': t('Compraria', 'Would buy'),
                  'again': t('Voltar a testar', 'Try again'),
                  'no': t('Não compraria', 'Would skip'),
                }.entries)
                  ChoiceChip(
                    label: Text(option.value),
                    selected: _decision == option.key,
                    onSelected: (v) =>
                        setState(() => _decision = v ? option.key : ''),
                  ),
              ],
            ),
            _field('occasion', 'Ocasião', 'Occasion'),
            _field('duration', 'Duração na pele', 'Longevity on skin'),
            _field('projection', 'Projeção', 'Projection'),
            if (!_wishing) ...[
              _field(
                'remaining',
                'Restante (ml)',
                'Remaining (ml)',
                numeric: true,
              ),
              _field('bought', 'Compra (AAAA-MM-DD)', 'Purchased (YYYY-MM-DD)'),
              _field('shop', 'Loja', 'Shop'),
              _field('batch', 'Lote', 'Batch'),
            ],
            const SizedBox(height: 12),
          ],
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialName != null) {
      _manual = true;
      _name.text = widget.initialName!;
    }
    final moving = widget.move;
    if (moving != null) {
      _kind = moving.kind;
      _intent = moving.intent;
      _favorite = moving.favorite;
      _decision = moving.decision;
      final data = moving.toJson();
      for (final key in [
        'manualStrength',
        'note',
        'occasion',
        'duration',
        'projection',
        'remaining',
        'bought',
        'shop',
        'batch',
      ]) {
        _extra[key] = data[key]?.toString() ?? '';
      }
      for (final key in ['priceCents', 'targetCents']) {
        if (data[key] != null) {
          _extra[key] = (data[key] / 100).toStringAsFixed(2);
        }
      }
      _manual = moving.fragrance == null;
      _name.text = moving.name;
      _house.text = moving.house;
      _volume.text = moving.volume?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    for (final controller in [_search, _name, _house, _volume]) {
      controller.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _top() {
    FocusScope.of(context).unfocus();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _submit() async {
    if (_saving ||
        (!_manual && _selected == null) ||
        !_form.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (widget.move == null &&
        widget.existing.any(
          (e) =>
              !e.archived &&
              !e.example &&
              e.destination == _destination &&
              (_manual
                  ? e.name.toLowerCase() == _name.text.trim().toLowerCase() &&
                        e.house.toLowerCase() ==
                            _house.text.trim().toLowerCase()
                  : e.catalogId == _selected!.id),
        )) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(c.t('Já tens este perfume', 'Already saved')),
          content: Text(c.t('Adicionar outro exemplar?', 'Add another copy?')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(c.t('Cancelar', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(c.t('Adicionar', 'Add')),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() {
      _saving = true;
      _failed = false;
    });
    final original =
        widget.move ?? CollectionEntry(id: newId(), destination: _destination);
    final entry = original
        .change({
          'destination': _destination.name,
          'catalogId': _manual
              ? (widget.move?.fragrance == null ? widget.move?.catalogId : null)
              : _selected!.id,
          'name': _manual ? _name.text.trim() : _selected!.name,
          'house': _manual ? _house.text.trim() : _selected!.house,
          'volume': ml(_volume.text),
          'kind': _kind,
          'intent': _intent,
          'favorite': _favorite,
          'decision': _decision,
          'remaining': ml(_extra['remaining'] ?? ''),
          'priceCents': cents(_extra['priceCents'] ?? ''),
          'targetCents': _moving ? null : cents(_extra['targetCents'] ?? ''),
          for (final k in [
            'note',
            'manualStrength',
            'occasion',
            'duration',
            'projection',
            'bought',
            'batch',
            'shop',
          ])
            k: _extra[k] ?? '',
        })
        .resolve(_manual ? null : _selected);
    try {
      await widget.onSave(entry);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
      return;
    }
    if (mounted) Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<OfflineCatalogue>(
        valueListenable: widget.catalogue,
        builder: (context, catalogue, _) =>
            _buildWithCatalogue(context, catalogue),
      );

  Widget _buildWithCatalogue(BuildContext context, OfflineCatalogue catalogue) {
    final palette = SteelPalette.of(context);
    final showForm = _manual || _selected != null;
    final results = showForm
        ? const <Fragrance>[]
        : catalogue.search(_search.text);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 470),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back),
                        label: Text(context.t('Voltar', 'Back')),
                      ),
                    ),
                  ),
                  Expanded(
                    child: CustomScrollView(
                      controller: _scroll,
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                          sliver: SliverList.list(
                            children: [
                              RouteReveal(
                                travel: const Offset(12, 12),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      context.t(
                                        'O TEU INVENTÁRIO',
                                        'YOUR INVENTORY',
                                      ),
                                      style: indexLabel(palette.accent),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _moving
                                          ? context.t(
                                              'Mover perfume',
                                              'Move fragrance',
                                            )
                                          : widget.edit
                                          ? context.t(
                                              'Editar perfume',
                                              'Edit fragrance',
                                            )
                                          : context.t(
                                              'Adicionar perfume',
                                              'Add fragrance',
                                            ),
                                      style: editorial(palette.ink, 40),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (!_moving)
                                ScentCueSegments<bool>(
                                  options: {
                                    false: context.t(
                                      'Do catálogo',
                                      'Catalogue',
                                    ),
                                    true: context.t(
                                      'Entrada manual',
                                      'Add manually',
                                    ),
                                  },
                                  value: _manual,
                                  onChanged: _saving
                                      ? null
                                      : (value) {
                                          setState(() {
                                            _manual = value;
                                            if (value && _name.text.isEmpty) {
                                              _name.text = _search.text.trim();
                                            }
                                          });
                                          _top();
                                        },
                                ),
                              const SizedBox(height: 20),
                              if (!showForm) ...[
                                CatalogSearchField(
                                  controller: _search,
                                  onChanged: (_) => setState(() {}),
                                ),
                                const SizedBox(height: 9),
                                if (results.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    child: TextButton(
                                      onPressed: () {
                                        setState(() {
                                          _manual = true;
                                          _name.text = _search.text.trim();
                                        });
                                        _top();
                                      },
                                      child: Text(
                                        context.t(
                                          'Nenhum resultado. Criar uma entrada manual',
                                          'No results. Add manually',
                                        ),
                                      ),
                                    ),
                                  ),
                              ] else ...[
                                if (!_manual) ...[
                                  ChosenPerfumeCue(
                                    key: ValueKey(_selected!.id),
                                    child: ScentCuePanel(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        12,
                                        12,
                                        5,
                                      ),
                                      child: Row(
                                        children: [
                                          if (_selected!.photo?.depiction ==
                                                  PhotoDepiction.bottle &&
                                              MediaQuery.sizeOf(context)
                                                      .width >=
                                                  350) ...[
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: ColoredBox(
                                                color: Colors.white,
                                                child: Image.asset(
                                                  _selected!.photo!.asset,
                                                  fit:
                                                      coverIds.contains(
                                                        _selected!.id,
                                                      )
                                                      ? BoxFit.cover
                                                      : BoxFit.contain,
                                                  width: 78,
                                                  height: 98,
                                                  excludeFromSemantics: true,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 13),
                                          ],
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  _selected!.house
                                                      .toUpperCase(),
                                                  style: indexLabel(
                                                    palette.accent,
                                                  ),
                                                ),
                                                const SizedBox(height: 5),
                                                Text(
                                                  [
                                                    _selected!.name,
                                                    if (_selected!
                                                        .concentration
                                                        .isNotEmpty)
                                                      _selected!.concentration,
                                                  ].join(' · '),
                                                  style: editorial(
                                                    palette.ink,
                                                    26,
                                                  ),
                                                ),
                                                if (!_moving)
                                                  TextButton(
                                                    onPressed: _saving
                                                        ? null
                                                        : () {
                                                            setState(
                                                              () => _selected =
                                                                  null,
                                                            );
                                                            _top();
                                                          },
                                                    child: Text(
                                                      context.t(
                                                        'Escolher outro',
                                                        'Choose another',
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 17),
                                ],
                                Form(
                                  key: _form,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (_manual) ...[
                                        TextFormField(
                                          controller: _name,
                                          textCapitalization:
                                              TextCapitalization.sentences,
                                          textInputAction: TextInputAction.next,
                                          enabled: !_saving && !_moving,
                                          maxLength: 80,
                                          decoration: InputDecoration(
                                            labelText: context.t(
                                              'Nome do perfume',
                                              'Fragrance name',
                                            ),
                                          ),
                                          validator: (value) =>
                                              value == null ||
                                                  value.trim().isEmpty
                                              ? context.t(
                                                  'Indica o nome do perfume.',
                                                  'Enter a fragrance name.',
                                                )
                                              : null,
                                        ),
                                        const SizedBox(height: 6),
                                        TextFormField(
                                          controller: _house,
                                          textCapitalization:
                                              TextCapitalization.words,
                                          textInputAction: TextInputAction.next,
                                          enabled: !_saving && !_moving,
                                          maxLength: 60,
                                          decoration: InputDecoration(
                                            labelText: context.t(
                                              'Marca (opcional)',
                                              'Brand (optional)',
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                      ],
                                      Text(
                                        context.t('GUARDAR EM', 'SAVE TO'),
                                        style: indexLabel(palette.accent),
                                      ),
                                      const SizedBox(height: 7),
                                      ScentCueSegments<Destination>(
                                        options: {
                                          Destination.collection: context.t(
                                            'Coleção',
                                            'Collection',
                                          ),
                                          Destination.wishlist: context.t(
                                            'Desejos',
                                            'Wishlist',
                                          ),
                                        },
                                        value: _destination,
                                        onChanged: _saving || _moving
                                            ? null
                                            : (value) => setState(
                                                () => _destination = value,
                                              ),
                                      ),
                                      const SizedBox(height: 20),
                                      Text(
                                        context.t('SE SOUBERES', 'OPTIONAL'),
                                        style: indexLabel(palette.accent),
                                      ),
                                      const SizedBox(height: 9),
                                      TextFormField(
                                        controller: _volume,
                                        enabled: !_saving,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        textInputAction: TextInputAction.done,
                                        decoration: const InputDecoration(
                                          labelText: 'Volume (ml)',
                                        ),
                                        validator: (value) {
                                          final text = value?.trim() ?? '';
                                          if (text.isEmpty) return null;
                                          final volume = ml(text);
                                          if (volume == null || volume <= 0) {
                                            return context.t(
                                              'Indica um volume entre 0,001 e 100 000 ml.',
                                              'Enter a volume from 0.001 to 100,000 ml.',
                                            );
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 12),
                                      _options(),
                                      if (_failed) ...[
                                        const SizedBox(height: 14),
                                        ScentCueNotice(
                                          message: context.t(
                                            'Não foi possível guardar neste dispositivo. Tenta novamente.',
                                            'Could not save on this device. Try again.',
                                          ),
                                          error: true,
                                        ),
                                      ],
                                      const SizedBox(height: 17),
                                      FilledButton(
                                        onPressed: _saving ? null : _submit,
                                        child: _saving
                                            ? Semantics(
                                                liveRegion: true,
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    ScentCueWaitIndicator(
                                                      color: palette.muted,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Flexible(
                                                      child: Text(
                                                        context.t(
                                                          'A guardar…',
                                                          'Saving…',
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              )
                                            : Text(
                                                _moving
                                                    ? context.t(
                                                        'Mover para a Coleção',
                                                        'Move to collection',
                                                      )
                                                    : context.t(
                                                        'Guardar em ${_destination.label}',
                                                        _wishing
                                                            ? 'Save to wishlist'
                                                            : 'Save to collection',
                                                      ),
                                              ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!showForm)
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            sliver: SliverList.builder(
                              itemCount: results.length,
                              itemBuilder: (context, index) {
                                final perfume = results[index];
                                return CatalogTile(
                                  key: ValueKey(perfume.id),
                                  fragrance: perfume,
                                  onTap: () {
                                    setState(() => _selected = perfume);
                                    _top();
                                  },
                                );
                              },
                            ),
                          ),
                        const SliverToBoxAdapter(child: SizedBox(height: 26)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
