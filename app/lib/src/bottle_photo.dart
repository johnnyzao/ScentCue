import 'dart:convert';

import 'package:flutter/services.dart';

enum PhotoDepiction { bottle, packaging }

class BottlePhoto {
  const BottlePhoto({
    required this.file,
    required this.depiction,
    required this.author,
    required this.source,
    required this.sourceUrl,
    required this.license,
    required this.licenseUrl,
  });

  final String file, author, source, sourceUrl, license, licenseUrl;
  final PhotoDepiction depiction;

  String get asset => 'assets/catalogue/photos/$file';
  String get label => depiction == PhotoDepiction.bottle
      ? 'Fotografia do frasco'
      : 'Fotografia da embalagem';

  static Future<Map<String, BottlePhoto>> load() async {
    try {
      final text = await rootBundle.loadString('assets/catalogue/photos.json');
      return BottlePhoto.read(text);
    } catch (_) {
      // The photo index is optional. Its failure must not hide the catalogue.
      return const {};
    }
  }

  static Map<String, BottlePhoto> read(String content) {
    final data = jsonDecode(content) as Map<String, dynamic>;
    if (data['schema'] != 1) return const {};
    final result = <String, BottlePhoto>{};
    for (final entry in (data['photos'] as Map<String, dynamic>).entries) {
      final info = entry.value as Map<String, dynamic>;
      final file = info['file'] as String;
      if (!RegExp(r'^[a-z0-9][a-z0-9-]*\.webp$').hasMatch(file)) continue;
      final depiction = switch (info['depiction']) {
        'frasco' => PhotoDepiction.bottle,
        'embalagem' => PhotoDepiction.packaging,
        _ => null,
      };
      if (depiction == null) continue;
      result[entry.key] = BottlePhoto(
        file: file,
        depiction: depiction,
        author: info['author'] as String,
        source: info['source'] as String,
        sourceUrl: info['sourceUrl'] as String,
        license: info['license'] as String,
        licenseUrl: info['licenseUrl'] as String,
      );
    }
    return Map.unmodifiable(result);
  }
}
