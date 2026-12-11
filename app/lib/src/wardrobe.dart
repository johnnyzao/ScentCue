import 'dart:convert';

import 'package:uuid/uuid.dart';

import 'collection_entry.dart';

String newId() => const Uuid().v4();
num? ml(String raw) {
  final text = raw.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d{1,6}(\.\d{1,3})?$').hasMatch(text)) return null;
  final value = num.parse(text);
  return value > 100000 ? null : value;
}

int? cents(String raw) {
  final text = raw.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(text)) return null;
  final parts = text.split('.');
  return int.parse(parts.first) * 100 +
      (parts.length == 1 ? 0 : int.parse(parts.last.padRight(2, '0')));
}

String money(int n, {bool english = false}) {
  final v = (n / 100).toStringAsFixed(2);
  return english ? '€$v' : '${v.replaceAll('.', ',')} €';
}

String dayKey(DateTime d) => d.toLocal().toIso8601String().substring(0, 10);

List<CollectionEntry> rotation(
  List<CollectionEntry> entries,
  DateTime now, {
  String occasion = '',
}) {
  final list = entries.where((e) => e.available).toList();
  int score(CollectionEntry e) {
    final last = e.lastWear;
    final days = last == null ? 40 : now.difference(last).inDays.clamp(0, 40);
    return days +
        (e.favorite ? 6 : 0) +
        (occasion.isNotEmpty &&
                e.occasion.toLowerCase() == occasion.toLowerCase()
            ? 45
            : 0);
  }

  final salt = dayKey(now);
  int tie(String id) =>
      ('$salt/$id').codeUnits.fold(7, (n, x) => (n * 31 + x) % 1000003);
  list.sort((a, b) {
    final diff = score(b).compareTo(score(a));
    return diff != 0 ? diff : tie(a.id).compareTo(tie(b.id));
  });
  return list;
}

typedef MergeResult = ({List<CollectionEntry> entries, int conflicts});

/// Absence relative to base means deletion. Concurrent edits never silently
/// overwrite each other. Keep the second version as an archived recovery copy.
MergeResult reconcile(
  List<CollectionEntry> base,
  List<CollectionEntry> local,
  List<CollectionEntry> remote,
) {
  Map<String, CollectionEntry> index(List<CollectionEntry> list) => {
    for (final e in list) e.id: e,
  };
  final b = index(base), l = index(local), r = index(remote);
  final result = <CollectionEntry>[];
  var conflicts = 0;
  bool same(Object? x, Object? y) => jsonEncode(x) == jsonEncode(y);
  for (final id in {...l.keys, ...r.keys}) {
    final old = b[id], here = l[id], there = r[id];
    if (same(here, there) || same(there, old)) {
      if (here != null) result.add(here);
      continue;
    }
    if (same(here, old)) {
      if (there != null) result.add(there);
      continue;
    }
    if (here != null && there != null && old != null) {
      final edits = <String, dynamic>{};
      var clash = false;
      final a = here.toJson(), z = there.toJson(), o = old.toJson();
      for (final key in a.keys) {
        if (same(a[key], o[key])) {
          edits[key] = z[key];
          continue;
        }
        if (same(z[key], o[key]) || same(a[key], z[key])) continue;
        if (key == 'wears' || key == 'tiers') {
          final h = a[key] as Map, t = z[key] as Map, v = o[key] as Map;
          final merged = <String, String>{};
          for (final k in {...h.keys, ...t.keys}) {
            if (h[k] != v[k] && t[k] != v[k] && h[k] != t[k]) clash = true;
            final value = h[k] == v[k] ? t[k] : h[k];
            if (value != null) merged[k] = value;
          }
          edits[key] = merged;
        } else {
          clash = true;
        }
      }
      if (!clash) {
        result.add(here.change(edits));
        continue;
      }
    }
    conflicts++;
    if (here != null && there != null) result.add(there);
    result.add((here ?? there!).change({'id': newId(), 'archived': true}));
  }
  return (entries: result, conflicts: conflicts);
}

/// A backup has no common ancestor with the local collection. Retain the
/// active local copy and archive differing imports under repeatable IDs.
MergeResult mergeBackup(
  List<CollectionEntry> local,
  List<CollectionEntry> imported,
) {
  final rows = {for (final e in local) e.id: e};
  final reserved = imported.map((e) => e.id).toSet();
  var conflicts = 0;
  for (final entry in imported) {
    final existing = rows[entry.id];
    if (existing == null) {
      rows[entry.id] = entry;
      continue;
    }
    final content = jsonEncode(entry);
    if (jsonEncode(existing) == content) continue;
    for (var attempt = 0; ; attempt++) {
      final id = const Uuid().v5(
        Namespace.url.value,
        'scent-cue/restore/$attempt/$content',
      );
      final copy = entry.change({'id': id, 'archived': true});
      if (jsonEncode(rows[id]) == jsonEncode(copy)) break;
      if (rows.containsKey(id) || reserved.contains(id)) continue;
      rows[id] = copy;
      conflicts++;
      break;
    }
  }
  return (entries: rows.values.toList(), conflicts: conflicts);
}
