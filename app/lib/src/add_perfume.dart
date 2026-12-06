import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'catalog_search.dart';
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
  });

  final Destination initialDestination;
  final Future<void> Function(CollectionEntry) onSave;
  final ValueListenable<OfflineCatalogue> catalogue;
  final Fragrance? initialFragrance;
  final CollectionEntry? move;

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
  bool get _moving => widget.move != null;

  @override
  void initState() {
    super.initState();
    final moving = widget.move;
    if (moving != null) {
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
    setState(() {
      _saving = true;
      _failed = false;
    });
    final entry = CollectionEntry(
      id: widget.move?.id ?? 'local-${DateTime.now().microsecondsSinceEpoch}',
      destination: _destination,
      catalogId: _manual ? widget.move?.catalogId : _selected!.id,
      manualName: _manual ? _name.text.trim() : _selected!.name,
      manualHouse: _manual && _house.text.trim().isNotEmpty
          ? _house.text.trim()
          : _manual
          ? null
          : _selected!.house,
      volume: int.tryParse(_volume.text.trim()),
      priceCents: widget.move?.priceCents,
      example: widget.move?.example ?? false,
      fragrance: _manual ? null : _selected,
    );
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
                        label: const Text('Voltar'),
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
                                      'O TEU INVENTÁRIO',
                                      style: indexLabel(palette.accent),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _moving
                                          ? 'Mover perfume'
                                          : 'Adicionar perfume',
                                      style: editorial(palette.ink, 40),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (!_moving)
                                ScentCueSegments<bool>(
                                  options: const {
                                    false: 'Do catálogo',
                                    true: 'Entrada manual',
                                  },
                                  value: _manual,
                                  onChanged: _saving
                                      ? null
                                      : (value) {
                                          setState(() => _manual = value);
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
                                    child: Text(
                                      'Nenhum resultado. Podes criar uma entrada manual.',
                                      style: TextStyle(color: palette.muted),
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
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _selected!.house.toUpperCase(),
                                            style: indexLabel(palette.accent),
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
                                            style: editorial(palette.ink, 26),
                                          ),
                                          if (!_moving)
                                            TextButton(
                                              onPressed: _saving
                                                  ? null
                                                  : () {
                                                      setState(
                                                        () => _selected = null,
                                                      );
                                                      _top();
                                                    },
                                              child: const Text(
                                                'Escolher outro',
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
                                          decoration: const InputDecoration(
                                            labelText: 'Nome do perfume',
                                          ),
                                          validator: (value) =>
                                              value == null ||
                                                  value.trim().isEmpty
                                              ? 'Indica o nome do perfume.'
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
                                          decoration: const InputDecoration(
                                            labelText: 'Marca (opcional)',
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                      ],
                                      Text(
                                        'GUARDAR EM',
                                        style: indexLabel(palette.accent),
                                      ),
                                      const SizedBox(height: 7),
                                      ScentCueSegments<Destination>(
                                        options: const {
                                          Destination.collection: 'Coleção',
                                          Destination.wishlist: 'Desejos',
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
                                        'SE SOUBERES',
                                        style: indexLabel(palette.accent),
                                      ),
                                      const SizedBox(height: 9),
                                      TextFormField(
                                        controller: _volume,
                                        enabled: !_saving,
                                        keyboardType: TextInputType.number,
                                        textInputAction: TextInputAction.done,
                                        decoration: const InputDecoration(
                                          labelText: 'Volume (ml)',
                                        ),
                                        validator: (value) {
                                          final text = value?.trim() ?? '';
                                          if (text.isEmpty) return null;
                                          final volume = int.tryParse(text);
                                          if (!RegExp(r'^\d{1,6}$')
                                                  .hasMatch(text) ||
                                              volume == null ||
                                              volume < 1 ||
                                              volume > 100000) {
                                            return 'Indica um volume inteiro entre 1 e 100 000 ml.';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 12),
                                      if (_failed) ...[
                                        const SizedBox(height: 14),
                                        const ScentCueNotice(
                                          message: 'Não foi possível guardar neste dispositivo. Tenta novamente.',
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
                                                    const Flexible(
                                                      child: Text('A guardar…'),
                                                    ),
                                                  ],
                                                ),
                                              )
                                            : Text(
                                                _moving
                                                    ? 'Mover para a Coleção'
                                                    : 'Guardar em ${_destination.label}',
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
