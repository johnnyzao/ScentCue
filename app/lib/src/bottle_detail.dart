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
  int? volume,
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
    this.onMove,
  });

  final Fragrance? fragrance;
  final CollectionEntry? entry;
  final String returnLabel, heroTag;
  final VoidCallback? onSave, onMove;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final perfume = fragrance ?? entry?.fragrance;
    final image = perfume?.assetId == null ? perfume?.photo : null;
    final name = entry?.name ?? perfume!.name;
    final house = entry?.house ?? perfume!.house;
    final notes = perfume?.notes ?? const <String>[];
    final volume = entry?.volume;
    final origin = entry == null
        ? 'CATÁLOGO LOCAL'
        : entry!.example
        ? 'REGISTO DE EXEMPLO'
        : entry!.catalogId == null
        ? 'ENTRADA MANUAL'
        : 'REGISTO PESSOAL';
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 470),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                    label: Text(returnLabel),
                  ),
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
                                'Sem volume registado',
                              if (entry != null) entry!.destination.label,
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
                                  ScentCueTag(country),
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
                    BottleViewer(
                      name: name,
                      assetId: perfume?.assetId,
                      bottlePhoto: perfume?.photo,
                      heroTag: heroTag,
                    ),
                    if (image != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => showScentCueDialog<void>(
                            context: context,
                            builder: (dialog) => AlertDialog(
                              title: const Text('Crédito da imagem'),
                              content: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(image.author),
                                  const SizedBox(height: 5),
                                  Text('${image.source} · ${image.license}'),
                                  const SizedBox(height: 5),
                                  const Text('Redimensionada para o catálogo.'),
                                  Wrap(
                                    children: [
                                      Link(
                                        uri: Uri.parse(image.sourceUrl),
                                        target: LinkTarget.blank,
                                        builder: (context, follow) =>
                                            TextButton(
                                              onPressed: follow,
                                              child: const Text(
                                                'Imagem original',
                                              ),
                                            ),
                                      ),
                                      Link(
                                        uri: Uri.parse(image.licenseUrl),
                                        target: LinkTarget.blank,
                                        builder: (context, follow) =>
                                            TextButton(
                                              onPressed: follow,
                                              child: const Text('Licença'),
                                            ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialog),
                                  child: const Text('Fechar'),
                                ),
                              ],
                            ),
                          ),
                          icon: const Icon(Icons.photo_outlined, size: 16),
                          label: const Text('Crédito da imagem'),
                        ),
                      ),
                    const SizedBox(height: 24),
                    ScentNotes(
                      notes: notes,
                      pyramid: perfume?.pyramid,
                      inspectMotion: Uri.base.queryParameters['motion'] == '1',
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
                          label: const Text('Pesquisar no Google'),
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
                              title: Text('Fonte · $source'),
                              content: SelectableText(
                                perfume!.sourceUrl ?? source,
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialog),
                                  child: const Text('Fechar'),
                                ),
                              ],
                            ),
                          ),
                          icon: const Icon(Icons.link, size: 18),
                          label: Text('Fonte · $source'),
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
                            ? 'Guardar perfume'
                            : 'Mover para a Coleção',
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
