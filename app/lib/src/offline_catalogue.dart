import 'dart:convert';

import 'package:flutter/services.dart';

import 'bottle_photo.dart';
import 'fragrance.dart';
import 'note_names.dart';

const arabianPerfumery = 'Perfumaria árabe';
const unclassifiedSegment = 'Por classificar';
const unrecordedOrigin = 'Origem por confirmar';

const _groups = {
  'a': 'àáâãäåāăą',
  'c': 'çćč',
  'd': 'đð',
  'e': 'èéêëēėęě',
  'g': 'ğ',
  'i': 'ìíîïīı',
  'l': 'ł',
  'n': 'ñńň',
  'o': 'òóôõöøō',
  'r': 'ř',
  's': 'śš',
  'u': 'ùúûüū',
  'y': 'ýÿ',
  'z': 'źżž',
  'ae': 'æ',
  'oe': 'œ',
  'ss': 'ß',
};
final _folding = {
  for (final entry in _groups.entries)
    for (final char in entry.value.split('')) char: entry.key,
};
final _variants = RegExp('[${_folding.keys.join()}]');
final _separators = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

String catalogueKey(String value) => value
    .toLowerCase()
    .replaceAllMapped(_variants, (match) => _folding[match[0]]!)
    .replaceAll(_separators, ' ')
    .trim();

typedef CatalogueFilters = ({String? brand, String? segment, String? origin});
const CatalogueFilters noCatalogueFilters = (
  brand: null,
  segment: null,
  origin: null,
);

class CatalogueFacet {
  const CatalogueFacet(this.id, this.label, this.count);
  final String id, label;
  final int count;
}

class OfflineCatalogue {
  OfflineCatalogue(Iterable<Fragrance> records, {this.version})
    : perfumes = List.unmodifiable(records) {
    final brands = <String, CatalogueFacet>{};
    final segments = <String, int>{}, origins = <String, int>{};
    final index = <String, Fragrance>{};
    for (final perfume in perfumes) {
      if (index.containsKey(perfume.id)) {
        throw FormatException(
          'Identificador repetido no catálogo: ${perfume.id}',
        );
      }
      index[perfume.id] = perfume;
      final brand = brands[perfume.brandId];
      brands[perfume.brandId] = CatalogueFacet(
        perfume.brandId,
        perfume.house,
        (brand?.count ?? 0) + 1,
      );
      segments.update(
        perfume.segment ?? unclassifiedSegment,
        (n) => n + 1,
        ifAbsent: () => 1,
      );
      origins.update(
        perfume.country ?? unrecordedOrigin,
        (n) => n + 1,
        ifAbsent: () => 1,
      );
      if (perfume.arabian) {
        origins.update(arabianPerfumery, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    byId = Map.unmodifiable(index);
    this.brands = List.unmodifiable(
      brands.values.toList()..sort(
        (a, b) => catalogueKey(a.label).compareTo(catalogueKey(b.label)),
      ),
    );
    segmentOptions = _facets(segments, last: unclassifiedSegment);
    originOptions = _facets(
      origins,
      first: arabianPerfumery,
      last: unrecordedOrigin,
    );
    _search = [
      for (final item in perfumes)
        (
          fragrance: item,
          name: catalogueKey(item.name),
          house: catalogueKey(item.house),
          text: catalogueKey(
            [
              item.name,
              item.house,
              item.segment ?? '',
              item.country ?? '',
              if (item.arabian) arabianPerfumery,
              item.concentration,
              switch (item.concentration) {
                'EDP' => 'eau de parfum',
                'EDT' => 'eau de toilette',
                'EDC' => 'eau de cologne',
                _ => '',
              },
              if (item.arabian) 'arabian',
              if (item.segment == 'Nicho') 'niche',
              for (final note in item.notes) ...[
                note,
                noteName(note, false),
                noteName(note, true),
              ],
              if (item.year != null) '${item.year}',
            ].join(' '),
          ),
        ),
    ];
  }

  static final basic = OfflineCatalogue(localFragrances);
  static const asset = 'assets/catalogue/catalogue.json';

  final String? version;
  final List<Fragrance> perfumes;
  late final Map<String, Fragrance> byId;
  late final List<CatalogueFacet> brands, segmentOptions, originOptions;
  late final List<
    ({Fragrance fragrance, String name, String house, String text})
  >
  _search;

  static List<CatalogueFacet> _facets(
    Map<String, int> counts, {
    String? first,
    String? last,
  }) => List.unmodifiable([
    if (counts.containsKey(first))
      CatalogueFacet(first!, first, counts[first]!),
    for (final entry
        in (counts.entries.toList()
          ..sort((a, b) => catalogueKey(a.key).compareTo(catalogueKey(b.key)))))
      if (entry.key != first && entry.key != last)
        CatalogueFacet(entry.key, entry.key, entry.value),
    if (counts.containsKey(last)) CatalogueFacet(last!, last, counts[last]!),
  ]);

  static Future<OfflineCatalogue> load() async {
    final photos = BottlePhoto.load();
    final content = await rootBundle.loadString(asset);
    return OfflineCatalogue.fromJson(content, photos: await photos);
  }

  factory OfflineCatalogue.fromJson(
    String contents, {
    Map<String, BottlePhoto> photos = const {},
  }) {
    final data = jsonDecode(contents) as Map<String, dynamic>;
    if (data['schema'] != 1) {
      throw const FormatException('Formato do catálogo desconhecido.');
    }
    final houses = data['brands'] as Map<String, dynamic>;
    final local = {for (final item in localFragrances) item.id: item};
    final catalogue = <Fragrance>[];
    for (final row in data['perfumes'] as List) {
      final id = row['id'] as String;
      final brandId = row['brand'] as String;
      final brand = houses[brandId] as Map<String, dynamic>;
      final model = local.remove(id);
      catalogue.add(
        Fragrance(
          id: id,
          assetId: model?.assetId,
          photo: photos[id],
          brandId: brandId,
          house: brand['name'] as String,
          name: model?.name ?? row['name'] as String,
          concentration:
              row['concentration'] as String? ?? model?.concentration ?? '',
          segment:
              row['segment'] as String? ??
              brand['segment'] as String? ??
              model?.segment,
          country: brand['country'] as String? ?? model?.country,
          arabian: brand['arabian'] == true || (model?.arabian ?? false),
          notes: List.unmodifiable(
            (row['notes'] as List? ?? model?.notes ?? []).cast<String>(),
          ),
          pyramid: switch (row['pyramid']) {
            final Map<String, dynamic> tiers => NotePyramid.fromJson(tiers),
            _ => model?.pyramid,
          },
          year: row['year'] as int?,
          source: row['noteSource'] == null
              ? row['source'] as String?
              : 'Chanel · Openfume',
          sourceUrl: (row['noteSource'] ?? row['url']) as String?,
        ),
      );
    }
    if (catalogue.isEmpty) {
      throw const FormatException('O catálogo não tem perfumes.');
    }
    return OfflineCatalogue([
      for (final item in local.values) item.withPhoto(photos[item.id]),
      ...catalogue,
    ], version: data['version'] as String);
  }

  List<Fragrance> search(
    String query, {
    CatalogueFilters filters = noCatalogueFilters,
    Set<String> include = const {},
    Set<String> avoid = const {},
  }) {
    final key = catalogueKey(query);
    if (key.isEmpty &&
        filters == noCatalogueFilters &&
        include.isEmpty &&
        avoid.isEmpty) {
      return perfumes;
    }
    final terms = key.isEmpty ? const <String>[] : key.split(' ');
    final exact = <Fragrance>[], starts = <Fragrance>[], other = <Fragrance>[];
    for (final record in _search) {
      final item = record.fragrance;
      if (filters.brand != null && item.brandId != filters.brand) continue;
      if (filters.segment != null &&
          (item.segment ?? unclassifiedSegment) != filters.segment) {
        continue;
      }
      if (filters.origin == arabianPerfumery) {
        if (!item.arabian) continue;
      } else if (filters.origin != null &&
          (item.country ?? unrecordedOrigin) != filters.origin) {
        continue;
      }
      if (!terms.every(record.text.contains)) continue;
      if (include.isNotEmpty || avoid.isNotEmpty) {
        final notes = item.notes.map((s) => noteName(s, false)).toSet();
        if (notes.isEmpty ||
            !notes.containsAll(include) ||
            notes.any(avoid.contains)) {
          continue;
        }
      }
      if (record.name == key || record.house == key) {
        exact.add(item);
      } else if (key.isNotEmpty && record.name.startsWith(key)) {
        starts.add(item);
      } else {
        other.add(item);
      }
    }
    return [...exact, ...starts, ...other];
  }
}
