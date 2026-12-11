import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'collection_entry.dart';

typedef CollectionStore = ({
  Future<List<CollectionEntry>> Function() load,
  Future<void> Function(List<CollectionEntry>) save,
});

List<CollectionEntry> validateEntries(Object? raw) {
  if (raw is! List || raw.length > 50000) {
    throw const FormatException('entries');
  }
  final ids = <String>{};
  return raw.map((row) {
    final e = CollectionEntry.fromJson(row as Json);
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,128}$').hasMatch(e.id) ||
        !ids.add(e.id) ||
        (e.catalogId == null && (e.manualName ?? '').trim().isEmpty) ||
        !['bottle', 'sample', 'decant'].contains(e.kind) ||
        !['try', 'buy', 'tested'].contains(e.intent) ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(e.currency) ||
        [e.volume, e.remaining].nonNulls.any(
          (v) =>
              !v.isFinite ||
              v < 0 ||
              v > 100000 ||
              (v * 1000 - (v * 1000).round()).abs() > 0.00001,
        ) ||
        e.volume == 0 ||
        (e.remaining ?? 0) > (e.volume ?? 100000) ||
        [
          e.priceCents,
          e.targetCents,
        ].nonNulls.any((v) => v < 0 || v > 999999999) ||
        e.wears.values.any((s) => DateTime.tryParse(s) == null) ||
        e.tiers.values.any((s) => !['S', 'A', 'B', 'C', 'D'].contains(s)) ||
        (e.bought.isNotEmpty && DateTime.tryParse(e.bought) == null)) {
      throw const FormatException('entry');
    }
    return e;
  }).toList();
}

String backup(List<CollectionEntry> entries) => jsonEncode({
  'schema': 2,
  'entries': entries.where((e) => !e.example).toList(),
});
List<CollectionEntry> restore(String source) {
  final data = jsonDecode(source);
  if (data is! Json || data['schema'] != 2) {
    throw const FormatException('schema');
  }
  return validateEntries(data['entries']).where((e) => !e.example).toList();
}

String spreadsheet(List<CollectionEntry> entries) {
  String quote(Object? value) {
    var s = value?.toString() ?? '';
    if (RegExp(r'^\s*[=+@-]').hasMatch(s)) s = "'$s";
    return '"${s.replaceAll('"', '""')}"';
  }

  final rows = entries.where((e) => !e.example).map((e) => e.toJson()).toList();
  final keys = const CollectionEntry(
    id: '',
    destination: Destination.collection,
  ).toJson().keys;
  return '\uFEFF${[keys.join(','), for (final row in rows) keys.map((k) {
      final v = row[k];
      return quote(v is List || v is Map ? jsonEncode(v) : v);
    }).join(',')].join('\r\n')}';
}

/// Read the old value exactly once. Only a verified v2 document replaces it.
Future<List<CollectionEntry>> migrate({
  required Future<String?> Function() current,
  required Future<String?> Function() legacy,
  required Future<void> Function(String) commit,
}) async {
  final saved = await current();
  if (saved != null) {
    final currentDoc = jsonDecode(saved) as Json;
    if (currentDoc['schema'] != 2) {
      throw const FormatException('schema');
    }
    return validateEntries(currentDoc['entries']);
  }
  final old = await legacy();
  final entries = old == null
      ? <CollectionEntry>[]
      : validateEntries(jsonDecode(old));
  final document = jsonEncode({'schema': 2, 'entries': entries});
  if (validateEntries((jsonDecode(document) as Json)['entries']).length !=
      entries.length) {
    throw const FormatException();
  }
  await commit(document);
  return entries;
}

class LocalCollection {
  static const storageKey = 'acorde.entries.v1';
  LocalCollection({this.databasePath = 'scent_cue.db', this.legacyReader});
  final String databasePath;
  final Future<String?> Function()? legacyReader;
  late final _prefs = SharedPreferencesAsync();
  Future<void> close() async {
    if (!kIsWeb) await (await _db).close();
  }

  String profile = 'guest';
  CollectionStore get store => (load: load, save: save);
  late final Future<Database> _db = openDatabase(
    databasePath,
    version: 1,
    onCreate: (db, _) => db.execute(
      'CREATE TABLE docs (id TEXT PRIMARY KEY, body TEXT NOT NULL)',
    ),
  );
  Future<String?> read(String id) async {
    if (kIsWeb) return _prefs.getString('scent.v2.$id');
    final rows = await (await _db).query(
      'docs',
      where: 'id=?',
      whereArgs: [id],
    );
    return rows.firstOrNull?['body'] as String?;
  }

  Future<void> write(String id, String data) async {
    if (kIsWeb) {
      await _prefs.setString('scent.v2.$id', data);
      if (await read(id) != data) throw StateError('Storage full');
      return;
    }
    await _atomic({id: data});
  }

  Future<void> _atomic(Map<String, String> values) async {
    await (await _db).transaction((t) async {
      for (final pair in values.entries) {
        await t.insert('docs', {
          'id': pair.key,
          'body': pair.value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        final saved = await t.query(
          'docs',
          where: 'id=?',
          whereArgs: [pair.key],
        );
        if (saved.single['body'] != pair.value) {
          throw StateError('Integrity check failed');
        }
      }
    });
  }

  Future<void> acceptSync(String id, String data) async {
    if (id == 'guest' || (profile != 'guest' && profile != id)) {
      throw StateError('wrong profile');
    }
    restore(data);
    final fields = {
      id: data,
      'base.$id': data,
      'enabled.$id': 'yes',
      if (profile == 'guest') 'guest': backup([]),
    };
    if (kIsWeb) {
      for (final v in fields.entries) {
        await write(v.key, v.value);
      }
    } else {
      await _atomic(fields);
    }
    profile = id;
  }

  Future<List<CollectionEntry>> load() {
    final id = profile;
    return migrate(
      current: () => read(id),
      legacy: () async => id == 'guest'
          ? await (legacyReader?.call() ?? _prefs.getString(storageKey))
          : null,
      commit: (data) => write(id, data),
    );
  }

  Future<void> save(List<CollectionEntry> entries) {
    validateEntries(entries.map((e) => e.toJson()).toList());
    return write(profile, jsonEncode({'schema': 2, 'entries': entries}));
  }

  Future<void> clear(String id) async {
    final docs = {id: backup([]), 'base.$id': backup([]), 'enabled.$id': 'no'};
    if (kIsWeb) {
      for (final doc in docs.entries) {
        await write(doc.key, doc.value);
      }
    } else {
      await _atomic(docs);
    }
    if (id == 'guest') await _prefs.remove(storageKey);
  }
}
