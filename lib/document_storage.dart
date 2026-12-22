import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:idb_shim/idb_shim.dart';

import 'document_storage_factory_stub.dart'
    if (dart.library.js_interop) 'document_storage_factory_web.dart'
    if (dart.library.io) 'document_storage_factory_native.dart' as storage_factory;

import 'l10n/storage_failure.dart';

class DocumentStorage {
  DocumentStorage._();

  static const _databaseName = 'readcon-document-files';
  static const _databaseVersion = 1;
  static const _metadataStoreName = 'documents';
  static const _chunksStoreName = 'document_chunks';
  static const chunkSize = 1024 * 1024;

  static Future<Database>? _databaseFuture;
  static IdbFactory? _factoryOverride;
  static final math.Random _random = math.Random.secure();

  static String createId() =>
      'doc-${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt((1 << 31) * 2)}';

  static Future<Database> get _database =>
      _databaseFuture ??= _openDatabase();

  static void useFactoryForTesting(IdbFactory idbFactory) => useFactory(idbFactory);

  static void useFactory(IdbFactory idbFactory) {
    _chunks.clear();
    _factoryOverride = idbFactory;
    _databaseFuture = null;
  }

  static Future<Database> _openDatabase() async {
    final idbFactory =
        _factoryOverride ?? await storage_factory.createDocumentStorageFactory();
    final database = await idbFactory.open(
      _databaseName,
      version: _databaseVersion,
      onUpgradeNeeded: (event) {
        if (event.oldVersion < 1) {
          event.database.createObjectStore(_metadataStoreName);
          event.database.createObjectStore(_chunksStoreName);
        }
      },
    );
    database.onVersionChange.listen((_) => database.close());
    return database;
  }

  static String _chunkKey(String id, int index) => '$id:$index';

  static Uint8List _asBytes(Object? value) {
    if (value is Uint8List) return value;
    if (value is List) return Uint8List.fromList(value.cast<int>());
    throw StateError(StorageFailure.invalidDocumentBlock.message);
  }

  // Older libraries acquire a revision on first backup. Replacing a file
  // replaces its entire metadata record, even for a same-length overwrite.
  static Future<({String revision, int length, List<String> hashes})>
      backupInfo(String id, String key, {String? expected, List<String>? hashes}) async {
    final db = await _database;
    final tx = db.transaction(_metadataStoreName, idbModeReadWrite);
    final store = tx.objectStore(_metadataStoreName);
    final raw = await store.getObject(id);
    if (raw is! Map || (expected != null && raw['revision'] != expected)) {
      await tx.completed;
      throw StateError(StorageFailure.documentSyncChange.message);
    }
    final metadata = Map<String, dynamic>.from(raw);
    if (metadata['revision'] == null || hashes != null) {
      metadata['revision'] ??= createId();
      if (hashes != null) metadata[key] = hashes;
      await store.put(metadata, id);
    }
    await tx.completed;
    final cached = metadata[key];
    return (
      revision: metadata['revision'] as String,
      length: (metadata['length'] as num).toInt(),
      hashes: cached is List ? cached.whereType<String>().toList() : <String>[],
    );
  }

  static Future<int> length(String id) async {
    final database = await _database;
    final transaction = database.transaction(
      _metadataStoreName,
      idbModeReadOnly,
    );
    final metadata = await transaction
        .objectStore(_metadataStoreName)
        .getObject(id);
    await transaction.completed;
    if (metadata is! Map) {
      throw StateError(StorageFailure.missingLibraryDocument.message);
    }
    return (metadata['length'] as num).toInt();
  }

  static Future<void> writeBytes(String id, Uint8List bytes) =>
      writeStream(id, Stream<Uint8List>.value(bytes));

  static Future<void> writeStream(
    String id,
    Stream<List<int>> stream, {
    int? maxBytes,
  }) async {
    await delete(id);
    final builder = BytesBuilder(copy: true);
    var totalLength = 0;
    var chunkIndex = 0;

    Future<void> persistChunk() async {
      final chunk = builder.takeBytes();
      if (chunk.isEmpty) return;
      final database = await _database;
      final transaction = database.transaction(
        _chunksStoreName,
        idbModeReadWrite,
      );
      await transaction
          .objectStore(_chunksStoreName)
          .put(chunk, _chunkKey(id, chunkIndex));
      await transaction.completed;
      totalLength += chunk.length;
      chunkIndex++;
    }

    try {
      await for (final incoming in stream) {
        var offset = 0;
        while (offset < incoming.length) {
          final available = chunkSize - builder.length;
          final count = math.min(available, incoming.length - offset);
          if (maxBytes != null &&
              totalLength + builder.length + count > maxBytes) {
            throw FormatException(
              StorageFailure.documentLimit.message,
            );
          }
          builder.add(
            incoming is Uint8List
                ? Uint8List.sublistView(incoming, offset, offset + count)
                : incoming.sublist(offset, offset + count),
          );
          offset += count;
          if (builder.length == chunkSize) await persistChunk();
        }
      }
      if (builder.length > 0) await persistChunk();

      final database = await _database;
      final transaction = database.transaction(
        _metadataStoreName,
        idbModeReadWrite,
      );
      await transaction.objectStore(_metadataStoreName).put({
        'revision': createId(),
        'length': totalLength,
        'chunkCount': chunkIndex,
      }, id);
      await transaction.completed;
    } catch (_) {
      await _deleteChunks(id, chunkIndex);
      rethrow;
    }
  }

  static final _chunks = <String, Uint8List>{};

  static Future<int> readRange(
    String id,
    Uint8List target,
    int position,
    int requestedSize,
  ) async {
    if (position < 0 || requestedSize < 0) {
      throw RangeError(StorageFailure.invalidReadRange.message);
    }
    if (requestedSize == 0) return 0;

    final totalLength = await length(id);
    if (position >= totalLength) return 0;

    final bytesToRead = math.min(
      math.min(requestedSize, target.length),
      totalLength - position,
    );
    var copied = 0;
    while (copied < bytesToRead) {
      final absolutePosition = position + copied;
      final chunkIndex = absolutePosition ~/ chunkSize;
      final offsetInChunk = absolutePosition % chunkSize;
      final key = _chunkKey(id, chunkIndex);
      var chunk = _chunks.remove(key);
      if (chunk == null) {
        final database = await _database;
        final transaction = database.transaction(_chunksStoreName, idbModeReadOnly);
        final value = await transaction.objectStore(_chunksStoreName).getObject(key);
        await transaction.completed;
        chunk = _asBytes(value);
      }
      if ((const bool.fromEnvironment('dart.library.io') || _factoryOverride != null) &&
          requestedSize < chunkSize) {
        _chunks[key] = chunk;
        if (_chunks.length > 6) _chunks.remove(_chunks.keys.first);
      }
      final count = math.min(
        bytesToRead - copied,
        chunk.length - offsetInChunk,
      );
      if (count <= 0) {
        throw StateError(StorageFailure.incompleteStorage.message);
      }
      target.setRange(
        copied,
        copied + count,
        chunk,
        offsetInChunk,
      );
      copied += count;
    }
    return copied;
  }

  static Stream<Uint8List> blocks(String id) async* {
    final total = await length(id);
    const size = 3 * chunkSize;
    for (var offset = 0; offset < total; offset += size) {
      final block = Uint8List(math.min(size, total - offset));
      if (await readRange(id, block, offset, block.length) != block.length) {
        throw StateError(StorageFailure.incompleteDocument.message);
      }
      yield block;
    }
  }

  static Future<Uint8List> readAll(String id) async {
    final totalLength = await length(id);
    final result = Uint8List(totalLength);
    var position = 0;
    while (position < totalLength) {
      final count = await readRange(
        id,
        Uint8List.sublistView(result, position),
        position,
        math.min(chunkSize, totalLength - position),
      );
      if (count <= 0) {
        throw StateError(StorageFailure.documentReadFailure.message);
      }
      position += count;
    }
    return result;
  }

  static Future<void> delete(String id) async {
    final database = await _database;
    final transaction = database.transaction(
      _metadataStoreName,
      idbModeReadOnly,
    );
    final metadata = await transaction
        .objectStore(_metadataStoreName)
        .getObject(id);
    await transaction.completed;
    if (metadata is! Map) return;
    final chunkCount = (metadata['chunkCount'] as num).toInt();
    await _deleteChunks(id, chunkCount);
    final deleteTransaction = database.transaction(
      _metadataStoreName,
      idbModeReadWrite,
    );
    await deleteTransaction.objectStore(_metadataStoreName).delete(id);
    await deleteTransaction.completed;
    _chunks.removeWhere((key, _) => key.startsWith('$id:'));
  }

  static Future<void> _deleteChunks(String id, int chunkCount) async {
    if (chunkCount <= 0) return;
    final database = await _database;
    final transaction = database.transaction(
      _chunksStoreName,
      idbModeReadWrite,
    );
    final store = transaction.objectStore(_chunksStoreName);
    final deletions = <Future<void>>[];
    for (var index = 0; index < chunkCount; index++) {
      deletions.add(store.delete(_chunkKey(id, index)));
    }
    await Future.wait(deletions);
    await transaction.completed;
  }
}
