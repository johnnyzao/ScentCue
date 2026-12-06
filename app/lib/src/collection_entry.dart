import 'fragrance.dart';

enum Destination {
  collection('Coleção', 'coleção'),
  wishlist('Desejos', 'lista de desejos');

  const Destination(this.label, this.place);
  final String label, place;
}

class CollectionEntry {
  const CollectionEntry({
    required this.id,
    required this.destination,
    this.catalogId,
    this.manualName,
    this.manualHouse,
    this.volume,
    this.priceCents,
    this.example = false,
    this.fragrance,
  });

  final String id;
  final Destination destination;
  final String? catalogId, manualName, manualHouse;
  final int? volume;
  // Retain existing saved metadata without showing or editing prices in the UI.
  final int? priceCents;
  final bool example;

  final Fragrance? fragrance;
  String get name => fragrance?.name ?? manualName ?? 'Perfume';
  String get house => fragrance?.house ?? manualHouse ?? '';

  CollectionEntry resolve(Fragrance? item) => CollectionEntry(
    id: id,
    destination: destination,
    catalogId: catalogId,
    manualName: manualName,
    manualHouse: manualHouse,
    volume: volume,
    priceCents: priceCents,
    example: example,
    fragrance: item,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'destination': destination.name,
    'catalogId': catalogId,
    'name': manualName,
    'house': manualHouse,
    'volume': volume,
    'priceCents': priceCents,
    'example': example,
  };

  factory CollectionEntry.fromJson(Map<String, dynamic> map) => CollectionEntry(
    id: map['id'] as String,
    destination: Destination.values.byName(map['destination'] as String),
    catalogId: map['catalogId'] as String?,
    manualName: map['name'] as String?,
    manualHouse: map['house'] as String?,
    volume: map['volume'] as int?,
    priceCents: map['priceCents'] as int?,
    example: map['example'] as bool,
  );
}

const exampleEntries = [
  CollectionEntry(
    id: 'example-armaf',
    catalogId: 'armaf',
    destination: Destination.collection,
    volume: 200,
    example: true,
  ),
  CollectionEntry(
    id: 'example-terre',
    catalogId: 'terre',
    destination: Destination.collection,
    volume: 100,
    example: true,
  ),
  CollectionEntry(
    id: 'example-aventus',
    catalogId: 'aventus',
    destination: Destination.wishlist,
    volume: 100,
    example: true,
  ),
];
