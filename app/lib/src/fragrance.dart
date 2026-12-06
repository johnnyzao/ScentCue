import 'bottle_photo.dart';

/// The phases a source lists separately: opening, heart and dry-down.
class NotePyramid {
  const NotePyramid({
    this.top = const [],
    this.heart = const [],
    this.base = const [],
  });

  factory NotePyramid.fromJson(Map<String, dynamic> json) {
    List<String> tier(String key) =>
        List.unmodifiable((json[key] as List? ?? const []).cast<String>());
    return NotePyramid(
      top: tier('top'),
      heart: tier('heart'),
      base: tier('base'),
    );
  }

  final List<String> top, heart, base;

  bool get isEmpty => top.isEmpty && heart.isEmpty && base.isEmpty;
}

class Fragrance {
  const Fragrance({
    required this.id,
    required this.brandId,
    required this.house,
    required this.name,
    this.segment,
    this.country,
    this.arabian = false,
    this.concentration = '',
    this.notes = const [],
    this.pyramid,
    this.year,
    this.source,
    this.sourceUrl,
    this.assetId,
    this.photo,
  });

  final String id, brandId, house, name, concentration;
  final String? segment, country, assetId, source, sourceUrl;
  final bool arabian;
  final int? year;
  final List<String> notes;
  final NotePyramid? pyramid;
  final BottlePhoto? photo;

  bool get hasBottlePicture => assetId != null || photo != null;

  Fragrance withPhoto(BottlePhoto? image) => image == null
      ? this
      : Fragrance(
          id: id,
          brandId: brandId,
          house: house,
          name: name,
          segment: segment,
          country: country,
          arabian: arabian,
          concentration: concentration,
          notes: notes,
          pyramid: pyramid,
          year: year,
          source: source,
          sourceUrl: sourceUrl,
          assetId: assetId,
          photo: image,
        );
}

// These IDs are already used by saved collections and by the Blender assets.
const localFragrances = [
  Fragrance(
    id: 'armaf',
    assetId: 'armaf',
    brandId: 'armaf',
    house: 'Armaf',
    name: 'Club de Nuit Intense Man',
    country: 'Emirados Árabes Unidos',
    arabian: true,
    concentration: 'EDP',
    notes: ['Limão', 'Abacaxi', 'Bétula', 'Almíscar'],
    source: 'Armaf',
    sourceUrl: 'https://armaf.com/products/club-de-nuit-intense-for-man',
  ),
  Fragrance(
    id: 'terre',
    assetId: 'terre',
    brandId: 'hermes',
    house: 'Hermès',
    name: 'Terre d’Hermès',
    segment: 'Designer',
    country: 'França',
    concentration: 'EDT',
    notes: ['Toranja', 'Sílex', 'Cedro'],
    source: 'Hermès',
    sourceUrl: 'https://www.hermes.com/uk/en/product/terre-d-hermes-eau-de-toilette-V107188V0/',
  ),
  Fragrance(
    id: 'aventus',
    assetId: 'aventus',
    brandId: 'creed',
    house: 'Creed',
    name: 'Aventus',
    segment: 'Nicho',
    concentration: 'EDP',
    notes: ['Bergamota', 'Abacaxi', 'Bétula', 'Patchouli'],
    source: 'Creed',
    sourceUrl: 'https://creedboutique.com/products/aventus',
  ),
  Fragrance(
    id: 'encre-noire',
    brandId: 'lalique',
    house: 'Lalique',
    name: 'Encre Noire',
    segment: 'Designer',
    country: 'França',
    concentration: 'EDT',
    source: 'Lalique',
    sourceUrl: 'https://fr.lalique.com/en/products/encre-noire-eau-de-toilette-m13201-1',
  ),
  Fragrance(
    id: 'tam-dao',
    brandId: 'diptyque',
    house: 'Diptyque',
    name: 'Tam Dao',
    segment: 'Nicho',
    country: 'França',
    concentration: 'EDP',
    source: 'Diptyque',
    sourceUrl: 'https://us.diptyqueparis.com/en-us/products/eau-de-parfum-tam-dao-tamdaop75cv1',
  ),
];
