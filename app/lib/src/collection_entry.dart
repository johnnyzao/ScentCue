import 'fragrance.dart';

enum Destination {
  collection('Coleção', 'coleção'),
  wishlist('Desejos', 'lista de desejos');

  const Destination(this.label, this.place);
  final String label, place;
}

typedef Json = Map<String, dynamic>;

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
    this.kind = 'bottle',
    this.remaining,
    this.bought = '',
    this.shop = '',
    this.batch = '',
    this.note = '',
    this.decision = '',
    this.occasion = '',
    this.impression = '',
    this.intent = 'try',
    this.targetCents,
    this.archived = false,
    this.wears = const {},
    this.tiers = const {},
    this.alternatives = const [],
    this.favorite = false,
    this.currency = 'EUR',
    this.manualStrength = '',
    this.projection = '',
    this.duration = '',
  });
  final String id,
      kind,
      bought,
      shop,
      batch,
      note,
      decision,
      occasion,
      impression,
      intent,
      currency,
      manualStrength,
      projection,
      duration;
  final Destination destination;
  final String? catalogId, manualName, manualHouse;
  final num? volume, remaining;
  final int? priceCents, targetCents;
  final bool example, archived, favorite;
  final Fragrance? fragrance;
  final Map<String, String> wears, tiers;
  final List<String> alternatives;

  String get name => fragrance?.name ?? manualName ?? 'Perfume';
  String get house => fragrance?.house ?? manualHouse ?? '';
  String get strength => fragrance?.concentration ?? manualStrength;
  bool get available =>
      destination == Destination.collection &&
      !archived &&
      !example &&
      remaining != 0;
  double? get costPerWear => priceCents == null || wears.isEmpty
      ? null
      : priceCents! / wears.length / 100;
  DateTime? get lastWear => wears.isEmpty
      ? null
      : wears.values
            .map(DateTime.parse)
            .reduce((a, b) => a.isAfter(b) ? a : b)
            .toLocal();
  CollectionEntry resolve(Fragrance? item) =>
      CollectionEntry.fromJson(toJson(), item);
  CollectionEntry change(Json values) => CollectionEntry.fromJson({
    ...toJson(),
    ...values,
  }, values.containsKey('catalogId') ? null : fragrance);
  Json toJson() => {
    'id': id,
    'destination': destination.name,
    'catalogId': catalogId,
    'name': manualName,
    'house': manualHouse,
    'volume': volume,
    'priceCents': priceCents,
    'example': example,
    'kind': kind,
    'remaining': remaining,
    'bought': bought,
    'shop': shop,
    'batch': batch,
    'note': note,
    'decision': decision,
    'occasion': occasion,
    'impression': impression,
    'intent': intent,
    'targetCents': targetCents,
    'archived': archived,
    'wears': wears,
    'tiers': tiers,
    'alternatives': alternatives,
    'favorite': favorite,
    'currency': currency,
    'manualStrength': manualStrength,
    'projection': projection,
    'duration': duration,
  };
  factory CollectionEntry.fromJson(Json m, [Fragrance? item]) =>
      CollectionEntry(
        id: m['id'] as String,
        destination: Destination.values.byName(m['destination'] as String),
        catalogId: m['catalogId'] as String?,
        manualName: m['name'] as String?,
        manualHouse: m['house'] as String?,
        volume: m['volume'] as num?,
        priceCents: m['priceCents'] as int?,
        example: m['example'] as bool,
        kind: m['kind'] ?? 'bottle',
        remaining: m['remaining'],
        bought: m['bought'] ?? '',
        shop: m['shop'] ?? '',
        batch: m['batch'] ?? '',
        note: m['note'] ?? '',
        decision: m['decision'] ?? '',
        occasion: m['occasion'] ?? '',
        impression: m['impression'] ?? '',
        intent: m['intent'] ?? 'try',
        targetCents: m['targetCents'],
        archived: m['archived'] ?? false,
        wears: Map<String, String>.from(m['wears'] ?? {}),
        tiers: Map<String, String>.from(m['tiers'] ?? {}),
        alternatives: List<String>.from(m['alternatives'] ?? []),
        favorite: m['favorite'] ?? false,
        currency: m['currency'] ?? 'EUR',
        manualStrength: m['manualStrength'] ?? '',
        projection: m['projection'] ?? '',
        duration: m['duration'] ?? '',
        fragrance: item,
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
