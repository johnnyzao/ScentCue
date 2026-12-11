import 'locale.dart';

import 'package:material_ui/material_ui.dart';

import 'bottle_photo.dart';
import 'atelier.dart';
import 'components/controls.dart';
import 'fragrance.dart';
import 'offline_catalogue.dart';
import 'scent_marks.dart';
import 'steel_theme.dart';

String catalogueCount(int count) => count.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ' ',
);

class CatalogSearchField extends StatelessWidget {
  const CatalogSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
  });
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => ScentCueSearchField(
    controller: controller,
    onChanged: onChanged,
    clearLabel: context.t('Limpar pesquisa', 'Clear search'),
    label: context.t('Pesquisar perfumes', 'Search fragrances'),
    hint: context.t('Nome, marca ou nota', 'Name, brand or note'),
  );
}

class CatalogTile extends StatelessWidget {
  const CatalogTile({
    super.key,
    required this.fragrance,
    required this.onTap,
    this.heroTag,
    this.status,
  });

  final Fragrance fragrance;
  final VoidCallback onTap;
  final String? heroTag, status;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final photo = fragrance.photo;
    final real = photo?.depiction == PhotoDepiction.bottle;
    final picture = real
        ? ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: ColoredBox(
              color: Colors.white,
              child: Image.asset(
                photo!.asset,
                fit: fragrance.id == cocoId || fragrance.id == santalId
                    ? BoxFit.cover
                    : BoxFit.contain,
                excludeFromSemantics: true,
              ),
            ),
          )
        : null;
    final meta = <(String, ScentSegment?)>[
      (fragrance.house, null),
      if (fragrance.concentration.isNotEmpty) (fragrance.concentration, null),
      if (fragrance.segment case final segment?)
        (facetLabel(context, segment), ScentSegment.fromLabel(segment)),
      if (fragrance.arabian)
        (facetLabel(context, arabianPerfumery), ScentSegment.arabe),
      if (photo?.depiction == PhotoDepiction.packaging)
        (context.t('Foto da embalagem', 'Packaging photo'), null),
      if (status case final value?) (value, null),
    ];
    final spans = <InlineSpan>[];
    for (var i = 0; i < meta.length; i++) {
      if (i > 0) spans.add(const TextSpan(text: ' · '));
      final (text, segment) = meta[i];
      if (segment != null) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: ScentSegmentShape(segment, size: 11),
            ),
          ),
        );
      }
      spans.add(TextSpan(text: text));
    }
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            if (picture != null) ...[
              SizedBox(
                width: 88,
                height: 100,
                child: heroTag == null
                    ? picture
                    : Hero(tag: heroTag!, child: picture),
              ),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fragrance.name,
                    style: editorial(palette.ink, 23),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Text.rich(
                    TextSpan(children: spans),
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.55,
                      color: palette.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, size: 19, color: palette.muted),
          ],
        ),
      ),
    );
  }
}
