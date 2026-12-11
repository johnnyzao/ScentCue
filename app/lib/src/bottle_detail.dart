import 'wardrobe.dart';
import 'locale.dart';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/link.dart';

import 'bottle_viewer.dart';
import 'collection_entry.dart';
import 'components/surfaces.dart';
import 'fragrance.dart';
import 'motion_cues.dart';
import 'offline_catalogue.dart';
import 'scent_marks.dart';
import 'scent_notes.dart';
import 'steel_theme.dart';

Uri perfumeSearchUri({
  required String name,
  required String house,
  String? concentration,
  num? volume,
}) => Uri.https('www.google.com', '/search', {
  'q': [
    if (house.isNotEmpty) house,
    name,
    if (concentration != null && concentration.isNotEmpty) concentration,
    if (volume != null) '$volume ml',
    'perfume',
  ].join(' '),
});

class BottleDetail extends StatelessWidget {
  const BottleDetail({
    super.key,
    required this.returnLabel,
    required this.heroTag,
    this.fragrance,
    this.entry,
    this.onSave,
    this.tools,
    this.onMove,
  });

  final Widget? tools;
  final Fragrance? fragrance;
  final CollectionEntry? entry;
  final String returnLabel, heroTag;
  final VoidCallback? onSave, onMove;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final perfume = fragrance ?? entry?.fragrance;
    final image = perfume?.photo;
    final name = entry?.name ?? perfume!.name;
    final house = entry?.house ?? perfume!.house;
    final notes = perfume?.notes ?? const <String>[];
    final volume = entry?.volume;
    final origin = entry == null
        ? context.t('CATÁLOGO LOCAL', 'OFFLINE CATALOGUE')
        : entry!.example
        ? context.t('REGISTO DE EXEMPLO', 'EXAMPLE')
        : entry!.catalogId == null
        ? context.t('ENTRADA MANUAL', 'MANUAL ENTRY')
        : context.t('REGISTO PESSOAL', 'PERSONAL ENTRY');
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 470),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back),
                          label: Text(returnLabel),
                        ),
                      ),
                    ),
                    ?tools,
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 7, 22, 24),
                  children: [
                    RouteReveal(
                      start: .05,
                      end: .62,
                      travel: const Offset(0, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            [
                              if (house.isNotEmpty) house.toUpperCase(),
                              origin,
                            ].join('  /  '),
                            style: indexLabel(palette.accent),
                          ),
                          const SizedBox(height: 8),
                          Text(name, style: editorial(palette.ink, 40)),
                          const SizedBox(height: 8),
                          Text(
                            [
                              if (perfume != null &&
                                  perfume.concentration.isNotEmpty)
                                perfume.concentration,
                              if (perfume?.year case final year?) '$year',
                              if (volume != null)
                                '$volume ml'
                              else if (entry != null)
                                context.t(
                                  'Sem volume registado',
                                  'Volume not recorded',
                                ),
                              if (entry != null)
                                context.t(
                                  entry!.destination.label,
                                  entry!.destination == Destination.collection
                                      ? 'Collection'
                                      : 'Wishlist',
                                ),
                            ].join(' · '),
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.muted,
                            ),
                          ),
                          if (perfume != null) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                if (perfume.segment case final segment?)
                                  ScentSegmentTag(segment),
                                if (perfume.country case final country?)
                                  ScentCueTag(facetLabel(context, country)),
                                if (perfume.arabian)
                                  const ScentSegmentTag(
                                    arabianPerfumery,
                                    segment: ScentSegment.arabe,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 17),
                    if (image != null || perfume?.assetId != null) ...[
                      if (image == null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            context.t('Estudo 3D', '3D study'),
                            style: indexLabel(palette.accent),
                          ),
                        ),
                      BottleViewer(
                        name: name,
                        assetId: image == null ? perfume?.assetId : null,
                        bottlePhoto: image,
                        heroTag: heroTag,
                      ),
                    ] else
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          context.t(
                            'Fotografia por confirmar',
                            'Photo pending verification',
                          ),
                          style: TextStyle(fontSize: 12, color: palette.muted),
                        ),
                      ),
                    if (perfume?.assetId != null && image != null)
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text(
                          context.t('Explorar estudo 3D', 'Explore 3D study'),
                        ),
                        children: [
                          BottleViewer(name: name, assetId: perfume!.assetId),
                        ],
                      ),
                    if (image != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => showScentCueDialog<void>(
                            context: context,
                            builder: (dialog) => AlertDialog(
                              title: Text(
                                context.t('Crédito da imagem', 'Image credit'),
                              ),
                              content: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(image.author),
                                  const SizedBox(height: 5),
                                  Text('${image.source} · ${image.license}'),
                                  const SizedBox(height: 5),
                                  Text(
                                    context.t(
                                      'Redimensionada para o catálogo.',
                                      'Resized for the catalogue.',
                                    ),
                                  ),
                                  Wrap(
                                    children: [
                                      Link(
                                        uri: Uri.parse(image.sourceUrl),
                                        target: LinkTarget.blank,
                                        builder: (context, follow) =>
                                            TextButton(
                                              onPressed: follow,
                                              child: Text(
                                                context.t(
                                                  'Imagem original',
                                                  'Original image',
                                                ),
                                              ),
                                            ),
                                      ),
                                      Link(
                                        uri: Uri.parse(image.licenseUrl),
                                        target: LinkTarget.blank,
                                        builder: (context, follow) =>
                                            TextButton(
                                              onPressed: follow,
                                              child: Text(
                                                context.t('Licença', 'Licence'),
                                              ),
                                            ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialog),
                                  child: Text(context.t('Fechar', 'Close')),
                                ),
                              ],
                            ),
                          ),
                          icon: const Icon(Icons.photo_outlined, size: 16),
                          label: Text(
                            context.t('Crédito da imagem', 'Image credit'),
                          ),
                        ),
                      ),
                    if (entry case final e?) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (e.kind == 'sample')
                            ScentCueTag(context.t('Amostra', 'Sample')),
                          if (e.kind == 'decant') const ScentCueTag('Decant'),
                          if (e.favorite)
                            ScentCueTag(context.t('Favorito', 'Favourite')),
                          if (e.occasion.isNotEmpty) ScentCueTag(e.occasion),
                          if (e.remaining != null)
                            ScentCueTag(
                              context.t(
                                'Restam ${e.remaining} ml',
                                '${e.remaining} ml left',
                              ),
                            ),
                          if (e.priceCents != null)
                            ScentCueTag(
                              '${context.t('Pago', 'Paid')} · ${e.currency == 'EUR' ? money(e.priceCents!, english: context.english) : '${(e.priceCents! / 100).toStringAsFixed(2)} ${e.currency}'}',
                            ),
                          if (e.targetCents != null)
                            ScentCueTag(
                              '${context.t('Objetivo', 'Target')} · ${money(e.targetCents!, english: context.english)}',
                            ),
                          if (e.duration.isNotEmpty)
                            ScentCueTag(
                              '${context.t('Duração', 'Longevity')} · ${e.duration}',
                            ),
                          if (e.projection.isNotEmpty)
                            ScentCueTag(
                              '${context.t('Projeção', 'Projection')} · ${e.projection}',
                            ),
                          if (e.manualStrength.isNotEmpty && perfume == null)
                            ScentCueTag(e.manualStrength),
                          for (final item in e.tiers.entries)
                            ScentCueTag('${item.key} · ${item.value}'),
                        ],
                      ),
                      if (e.shop.isNotEmpty ||
                          e.bought.isNotEmpty ||
                          e.batch.isNotEmpty)
                        Text(
                          [
                            e.shop,
                            e.bought,
                            if (e.batch.isNotEmpty)
                              context.t('Lote ${e.batch}', 'Batch ${e.batch}'),
                          ].where((s) => s.isNotEmpty).join(' · '),
                        ),
                    ],
                    if (entry?.note.isNotEmpty == true)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(entry!.note),
                      ),
                    const SizedBox(height: 24),
                    ScentNotes(
                      notes: notes,
                      pyramid: perfume?.pyramid,
                      inspectMotion:
                          (kDebugMode ||
                              const bool.fromEnvironment(
                                'SCENT_MOTION_REVIEW',
                              )) &&
                          Uri.base.queryParameters['motion'] == '1',
                    ),
                    const SizedBox(height: 17),
                    Divider(color: palette.line),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Link(
                        uri: perfumeSearchUri(
                          name: name,
                          house: house,
                          concentration: perfume?.concentration,
                          volume: volume,
                        ),
                        target: LinkTarget.blank,
                        builder: (context, follow) => TextButton.icon(
                          onPressed: follow,
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: Text(
                            context.t(
                              'Pesquisar no Google',
                              'Search on Google',
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (perfume?.source case final source?) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => showScentCueDialog<void>(
                            context: context,
                            builder: (dialog) => AlertDialog(
                              title: Text(
                                context.t(
                                  'Fonte · $source',
                                  'Source · $source',
                                ),
                              ),
                              content: SelectableText(
                                perfume!.sourceUrl ?? source,
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialog),
                                  child: Text(context.t('Fechar', 'Close')),
                                ),
                              ],
                            ),
                          ),
                          icon: const Icon(Icons.link, size: 18),
                          label: Text(
                            context.t('Fonte · $source', 'Source · $source'),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onSave != null || onMove != null)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: palette.line)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 9, 22, 10),
                    child: FilledButton.icon(
                      onPressed: onSave ?? onMove,
                      icon: Icon(
                        onSave != null ? Icons.add : Icons.arrow_forward,
                      ),
                      label: Text(
                        onSave != null
                            ? context.t('Guardar perfume', 'Save fragrance')
                            : context.t(
                                'Mover para a Coleção',
                                'Move to collection',
                              ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
