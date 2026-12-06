import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'collection_entry.dart';

typedef CollectionStore = ({
  Future<List<CollectionEntry>> Function() load,
  Future<void> Function(List<CollectionEntry>) save,
});

class LocalCollection {
  LocalCollection() : _preferences = SharedPreferencesAsync();

  // Keep the existing collection through the product rename.
  static const storageKey = 'acorde.entries.v1';
  final SharedPreferencesAsync _preferences;

  CollectionStore get store => (load: load, save: save);

  Future<List<CollectionEntry>> load() async {
    final stored = await _preferences.getString(storageKey);
    if (stored == null) return List.of(exampleEntries);
    final data = jsonDecode(stored) as List<dynamic>;
    return [
      for (final entry in data)
        CollectionEntry.fromJson(entry as Map<String, dynamic>),
    ];
  }

  Future<void> save(List<CollectionEntry> entries) =>
      _preferences.setString(storageKey, jsonEncode(entries));
}
