import 'dart:convert';

import 'package:sembast/sembast.dart';

import 'preferences_store_native.dart'
    if (dart.library.js_interop) 'preferences_store_web.dart' as platform;

import 'l10n/active_messages.dart';

const _pagePrefix = 'readcon_notebook_page_';
const _assetPrefix = 'readcon_notebook_asset_';

String notebookAssetKey(String page, String id) =>
    '$_assetPrefix${jsonEncode([page, id])}';

Iterable<String> _assetKeys(String page, Object? value) sync* {
  if (!page.startsWith(_pagePrefix) || value is! String ||
      !value.contains('"assetRefs"')) {
    return;
  }
  final body = jsonDecode(value);
  for (final id in body['assetRefs'] as List? ?? const []) {
    yield notebookAssetKey(page, id as String);
  }
}

String? expandNotebookAssets(String key, String? value, String? Function(String) read) {
  if (!key.startsWith(_pagePrefix) || value == null ||
      !value.contains('"assetRefs"')) {
    return value;
  }
  final body = jsonDecode(value) as Map<String, dynamic>;
  final refs = body.remove('assetRefs') as List?;
  if (refs == null) return value;
  final assets = <String, dynamic>{};
  for (final id in refs.cast<String>()) {
    final asset = read(notebookAssetKey(key, id));
    if (asset == null) throw FormatException(appMessages.missingAttachment);
    assets[id] = jsonDecode(asset);
  }
  body['assets'] = assets;
  return jsonEncode(body);
}

class PreferencesStore {
  PreferencesStore._(this._database, this._values);

  final Database _database;
  final StoreRef<String, Object?> _store = StoreRef<String, Object?>.main();
  final Map<String, Object?> _values;

  static Future<PreferencesStore> getInstance() => platform.openPreferences();

  static Future<PreferencesStore> fromDatabase(Database database) async {
    final store = StoreRef<String, Object?>.main();
    // Notebook bodies are needed only by the editor, export and search.
    final records = await store.find(
      database,
      finder: Finder(filter: Filter.custom(
        (record) => !record.key.toString().startsWith('readcon_layers:') &&
            !record.key.toString().startsWith(_assetPrefix) &&
            !record.key.toString().startsWith(_pagePrefix) &&
            !record.key.toString().startsWith('readcon_notebook_version_'),
      )),
    );
    final values = <String, Object?>{
      for (final record in records) record.key: record.value,
    };
    // Legacy lists remain a base snapshot. Apply atomic per-row updates.
    for (final key in _collections) {
      final list = values[key];
      if (list is! List) continue;
      values[key] = [
        for (var i = 0; i < list.length; i++)
          values[_row(key, i)] ?? list[i],
      ];
    }
    return PreferencesStore._(database, values);
  }

  static const _collections = {'books', 'flashcard_decks'};
  static String _row(String key, int i) => 'readcon_delta:$key:$i';

  Future<void> loadPages(List<String> keys) async {
    final missing = keys.where((key) => !_values.containsKey(key)).toList();
    if (missing.isEmpty) return;
    final root = _values['readcon_notebooks_v1'];
    final rows = await _database.transaction((txn) async {
      if (await _store.record('readcon_notebooks_v1').get(txn) != root) {
        throw StateError(appMessages.reopenToRead);
      }
      final bodies = await _store.records(missing).get(txn);
      final assets = [
        for (var i = 0; i < missing.length; i++)
          ..._assetKeys(missing[i], bodies[i]),
      ];
      if (assets.isEmpty) return bodies;
      final files = await _store.records(assets).get(txn);
      if (files.contains(null)) throw FormatException(appMessages.missingAttachment);
      missing.addAll(assets);
      return [...bodies, ...files];
    });
    if (root != _values['readcon_notebooks_v1']) {
      throw StateError(appMessages.notebookReadConflict);
    }
    for (var i = 0; i < missing.length; i++) {
      if (rows[i] != null) _values[missing[i]] = rows[i];
    }
  }

  Future<String?> readLayer(String key) async =>
      (await _store.record(key).get(_database)) as String?;

  Future<void> writeBook(
    int index, String value, Map<String, Object?> meta,
  ) async {
    final books = _values['books'] as List;
    await writeBatch({...meta, _row('books', index): value});
    books[index] = value;
  }

  // Reviews never change card media. Keep the last full row as the media
  // source until an edit, reordering or library replacement compacts it.
  Future<void> writeDeck(int index, String row, String header, Map<String, Object?> meta) async {
    final rows = _values['flashcard_decks'] as List;
    await writeBatch({
      ...meta,
      _row('flashcard_decks', index): row,
      'readcon_header:$index': header,
      for (final key in _values.keys)
        if (key.startsWith('readcon_card:$index:') || key == _review(index)) key: null,
    });
    rows[index] = row;
  }

  static String _review(int index) => 'readcon_review:$index';

  String _withReview(String base, int index) {
    final delta = getString(_review(index));
    if (delta == null) return base;
    final source = jsonDecode(base) as Map;
    final current = jsonDecode(delta) as Map;
    final cards = current['cards'] as List;
    final original = source['cards'] as List;
    if (source['id'] != current['id'] || cards.length != original.length) {
      throw StateError(appMessages.savedReviewDeckMismatch);
    }
    for (var i = 0; i < cards.length; i++) {
      if (cards[i]['id'] != original[i]['id']) {
        throw StateError(appMessages.savedReviewCardMismatch);
      }
      cards[i]['media'] = original[i]['media'] ?? [];
    }
    return jsonEncode(current);
  }

  final _reviews = <int, ({String base, String header, Map<int, String> patches, String merged})>{};

  Map<int, Map<int, String>> _cardChanges(int length) {
    final changes = <int, Map<int,String>>{};
    for (final key in _values.keys) {
      if (!key.startsWith('readcon_card:')) continue;
      final parts = key.split(':');
      final deck = int.parse(parts[1]);
      if (deck < 0 || deck >= length) {
        throw StateError(appMessages.savedReviewDeckMismatch);
      }
      (changes[deck] ??= {})[int.parse(parts[2])] = getString(key)!;
    }
    return changes;
  }

  List<(String, String Function())>? deckIndex({void Function(String)? onInvalid}) {
    final rows = _values['flashcard_decks'];
    final headers = _values['readcon_headers'];
    if (rows is! List || headers is! List || rows.length != headers.length || rows.isEmpty) return null;
    final changes = _cardChanges(rows.length);
    final result = <(String, String Function())>[];
    for (var i = 0; i < rows.length; i++) {
      final base = rows[i];
      final header = _values['readcon_header:$i'] ?? headers[i];
      final patches = changes[i];
      final review = _values[_review(i)];
      // Keep damaged overlays with their source when falling back to the
      // base row. A full save clears the separate patch keys.
      var reported = false;
      void preserve() {
        if (reported) return;
        reported = true;
        onInvalid!(jsonEncode([
          base, header, review,
          if (patches != null) {for (final e in patches.entries) '${e.key}': e.value},
        ]));
      }

      try {
        final row = _withReview(base as String, i);
        final indexed = _indexedRow(i, row, header as String, patches);
        if (onInvalid == null || patches == null) {
          result.add(indexed);
        } else {
          result.add((indexed.$1, () {
            try {
              return indexed.$2();
            } catch (_) {
              preserve();
              return row;
            }
          }));
        }
      } catch (_) {
        if (onInvalid == null) rethrow;
        preserve();
        if (base is String) result.add(('', () => base));
      }
    }
    return result;
  }

  (String, String Function()) _indexedRow(int index, String row, String header, Map<int,String>? changes) {
    return (header, () {
      if (changes == null) return row;
      final saved = _reviews[index];
      if (saved != null && saved.base == row && saved.header == header &&
          saved.patches.length == changes.length &&
          changes.entries.every((e) => saved.patches[e.key] == e.value)) {
        return saved.merged;
      }
      final data = jsonDecode(row) as Map;
      final cards = data['cards'] as List;
      final metadata = jsonDecode(header) as Map;
      if (metadata['id'] != null && metadata['id'] != data['id']) {
        throw StateError(appMessages.savedReviewDeckMismatch);
      }
      if (metadata.containsKey('settings')) data['settings'] = metadata['settings'];
      for (final entry in changes.entries) {
        final patch = jsonDecode(entry.value);
        final original = cards[entry.key];
        if (patch['deck'] != data['id'] || original['id'] != patch['card']['id']) {
          throw StateError(appMessages.savedReviewCardMismatch);
        }
        cards[entry.key] = patch['card']..['media'] = original['media'] ?? [];
      }
      final merged = jsonEncode(data);
      if (_reviews.length >= 32) _reviews.remove(_reviews.keys.first);
      _reviews[index] = (base: row, header: header, patches: changes, merged: merged);
      return merged;
    });
  }

  String? getString(String key) {
    final value = _values[key];
    if (key.startsWith('readcon_position:') && value is! String) return null;
    return expandNotebookAssets(key, value as String?, (id) => _values[id] as String?);
  }
  int? getInt(String key) => (_values[key] as num?)?.toInt();
  bool? getBool(String key) => _values[key] as bool?;
  List<String>? getStringList(String key) {
    final value = _values[key];
    if (key == 'flashcard_decks' && value is List) {
      final indexed = deckIndex();
      if (indexed != null) return [for (final row in indexed) row.$2()];
      // Headers are an optional index. Missing or incomplete headers must
      // not discard individual reviews on the next full save or export.
      final changes = _cardChanges(value.length);
      return [
        for (var i = 0; i < value.length; i++)
          _indexedRow(i, _withReview(value[i].toString(), i),
              getString('readcon_header:$i') ?? '{}', changes[i]).$2(),
      ];
    }
    return value is List ? value.map((item) => item.toString()).toList() : null;
  }

  Future<void> _put(String key, Object value) async {
    await _store.record(key).put(_database, value);
    _values[key] = value;
  }

  Future<void> setString(String key, String value) => _put(key, value);
  Future<void> setInt(String key, int value) => _put(key, value);
  Future<void> setBool(String key, bool value) => _put(key, value);
  Future<void> setStringList(String key, List<String> value) =>
      writeBatch({key: List<String>.from(value)});

  Future<void> remove(String key) async {
    if (_collections.contains(key)) return writeBatch({key: null});
    await _store.record(key).delete(_database);
    _values.remove(key);
  }

  Future<void> writeNotebook(Map<String, String?> batch) => writeBatch(batch);

  Future<void> writeBatch(Map<String, Object?> batch) async {
    const root = 'readcon_notebooks_v1';
    final expected = _values[root];
    const revision = 'readcon_local_revision';
    final expectedRevision = _values[revision];
    final changes = Map<String, Object?>.of(batch);
    if (batch.containsKey('flashcard_decks')) {
      if (!batch.containsKey('readcon_headers')) changes['readcon_headers'] = null;
      for (final key in _values.keys) {
        if (key.startsWith('readcon_card:') || key.startsWith('readcon_header:')) changes[key] = null;
      }
    }
    for (final key in _collections) {
      if (!batch.containsKey(key)) continue;
      final before = _values[key];
      final after = batch[key];
      if (before is! List) continue;
      if (key == 'flashcard_decks') {
        for (var i = 0; i < before.length; i++) {
          if (_values.containsKey(_review(i))) changes[_review(i)] = null;
        }
      }
      if (after is List && before.length == after.length &&
          !batch.containsKey(root) && !batch.containsKey('readcon_book_pages_version')) {
        changes.remove(key);
        for (var i = 0; i < after.length; i++) {
          if (before[i] != after[i]) changes[_row(key, i)] = after[i];
        }
      } else {
        for (var i = 0; i < before.length; i++) {
          final row = _row(key, i);
          if (_values.containsKey(row)) changes[row] = null;
        }
      }
    }
    await _database.transaction((txn) async {
      if ((batch.containsKey('readcon_book_pages_version') ||
              batch.containsKey(revision)) &&
          await _store.record(revision).get(txn) != expectedRevision) {
        throw StateError(appMessages.reopenToEdit);
      }
      if (batch.containsKey(root) &&
          await _store.record(root).get(txn) != expected) {
        throw StateError(appMessages.reopenToEdit);
      }
      // The page owns its attachments, including files retained by history.
      // A restore may delete a page that was never opened in this session.
      for (final e in batch.entries) {
        if (e.key.startsWith(_assetPrefix) && e.value == _values[e.key]) {
          changes.remove(e.key);
        }
        if (!e.key.startsWith(_pagePrefix)) continue;
        final old = _values[e.key] ?? await _store.record(e.key).get(txn);
        final retained = _assetKeys(e.key, e.value).toSet();
        for (final id in _assetKeys(e.key, old)) {
          if (!retained.contains(id)) changes[id] = null;
        }
      }
      for (final e in changes.entries) {
        final record = _store.record(e.key);
        if (e.value == null) {
          await record.delete(txn);
        } else {
          await record.put(txn, e.value);
        }
      }
    });
    if (batch.containsKey('flashcard_decks')) _reviews.clear();
    for (final e in changes.entries) {
      if (e.key.startsWith('readcon_layers:')) continue;
      if (e.value == null) {
        _values.remove(e.key);
      } else {
        _values[e.key] = e.value;
      }
    }
    for (final key in _collections) {
      if (batch.containsKey(key)) _values[key] = batch[key];
    }
  }

  Future<void> clear() async {
    await _store.delete(_database);
    _reviews.clear();
    _values.clear();
  }
}
