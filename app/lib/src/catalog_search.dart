import 'package:material_ui/material_ui.dart';

import 'bottle_viewer.dart';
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
    label: 'Pesquisar perfumes',
    hint: 'Nome, marca ou segmento',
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
    final picture = BottlePicture(
      assetId: fragrance.assetId,
      bottlePhoto: fragrance.photo,
    );
    final meta = <(String, ScentSegment?)>[
      (fragrance.house, null),
      if (fragrance.concentration.isNotEmpty) (fragrance.concentration, null),
      if (fragrance.segment case final segment?)
        (segment, ScentSegment.fromLabel(segment)),
      if (fragrance.arabian) (arabianPerfumery, ScentSegment.arabe),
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
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      leading: Container(
        width: 52,
        height: 56,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: palette.stage,
          borderRadius: BorderRadius.circular(5),
        ),
        child: heroTag == null ? picture : Hero(tag: heroTag!, child: picture),
      ),
      title: Text(
        fragrance.name,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text.rich(
        TextSpan(children: spans),
        style: TextStyle(fontSize: 12, color: palette.muted),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
