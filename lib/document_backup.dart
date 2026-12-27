import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'document_storage.dart';

import 'l10n/active_messages.dart';

typedef SaveBlock = Future<void> Function(String hash, Uint8List bytes);
typedef LoadBlock = Future<String> Function(String hash);

typedef CloudWriter = Future<void> Function(
  String hash,
  Future<Uint8List> Function() read,
);

Future<Object> backupDocument(String id, SaveBlock? save) => backupStoredFile(
  id,
  save == null ? null : (hash, read) async => save(hash, await read()),
);

/// The remote writer always checks existence. Only a missing remote block
/// needs local bytes on a warm backup. Verify those bytes before re-upload.
Future<Object> backupStoredFile(
  String id,
  CloudWriter? save, {
  bool audio = false,
}) async {
  if (save == null) {
    return base64.encoder.bind(DocumentStorage.blocks(id)).join();
  }
  const blockSize = 3 * DocumentStorage.chunkSize;
  final key = audio ? 'audioSha256' : 'blockSha256-$blockSize';
  final info = await DocumentStorage.backupInfo(id, key);
  if (info.length == 0 && !audio) {
    throw FormatException(appMessages.emptyDocument);
  }
  final count = audio ? 1 : (info.length + blockSize - 1) ~/ blockSize;
  final cached =
      info.hashes.length == count &&
      info.hashes.every(RegExp(r'^[a-f0-9]{64}$').hasMatch);
  Future<String> upload(int i) async {
    final offset = i * blockSize;
    final length = audio
        ? info.length
        : (info.length - offset).clamp(0, blockSize).toInt();
    Future<Uint8List> read() async {
      final bytes = Uint8List(length);
      if (await DocumentStorage.readRange(id, bytes, offset, length) !=
          length) {
        throw FormatException(appMessages.incompleteDocument);
      }
      return bytes;
    }

    if (cached) {
      final hash = info.hashes[i];
      await save(hash, () async {
        final bytes = await read();
        if (sha256.convert(bytes).toString() != hash) {
          throw FormatException(appMessages.localContentsChanged);
        }
        return bytes;
      });
      return hash;
    } else {
      final bytes = await read();
      final hash = sha256.convert(bytes).toString();
      await save(hash, () async => bytes);
      return hash;
    }
  }
  final hashes = <String>[];
  for (var start = 0; start < count; start += 2) {
    hashes.addAll(await Future.wait([
      upload(start),
      if (start + 1 < count) upload(start + 1),
    ]));
  }
  await DocumentStorage.backupInfo(
    id,
    key,
    expected: info.revision,
    hashes: cached ? null : hashes,
  );
  if (audio) return hashes.single;
  return {'blocks': hashes, 'length': info.length};
}

Stream<List<int>> restoreDocument(Object? value, LoadBlock? load) async* {
  if (value is String && value.isNotEmpty) {
    yield base64Decode(value);
    return;
  }
  if (load == null ||
      value is! Map ||
      value['blocks'] is! List ||
      value['length'] is! int ||
      (value['blocks'] as List).isEmpty) {
    throw FormatException(appMessages.invalidDocumentReference);
  }
  var remaining = value['length'] as int;
  final hashes = value['blocks'] as List;
  final valid = RegExp(r'^[a-f0-9]{64}$');
  if (hashes.any((hash) => hash is! String || !valid.hasMatch(hash))) {
    throw FormatException(appMessages.invalidBlockId);
  }
  // At most three responses in memory. Preserve manifest order even if
  // the network completes requests out of order.
  for (var i = 0; i < hashes.length; i += 3) {
    final batch = hashes.skip(i).take(3).cast<String>().toList();
    final responses = await Future.wait(batch.map((hash) => Future.sync(() => load(hash))));
    for (var j = 0; j < batch.length; j++) {
      final payload = jsonDecode(responses[j]);
      final bytes = base64Decode(payload['data'] as String);
      if (bytes.isEmpty ||
          bytes.length > remaining ||
          sha256.convert(bytes).toString() != batch[j]) {
        throw FormatException(appMessages.corruptBlock);
      }
      remaining -= bytes.length;
      yield bytes;
    }
  }
  if (remaining != 0) throw FormatException(appMessages.incompleteDocument);
}

/// Each local id may be claimed only once. Two books with identical content
/// must remain independently deletable.
class RestoreDocuments {
  static const _size = 3 * DocumentStorage.chunkSize;
  static const _key = 'blockSha256-$_size';
  final _available = <String, List<String>>{};
  final created = <String>[];

  Future<void> index(Iterable<String> ids) async {
    for (final id in ids.toSet()) {
      try {
        final info = await DocumentStorage.backupInfo(id, _key);
        if (info.length > 0 && info.hashes.length == (info.length + _size - 1) ~/ _size &&
            info.hashes.every(RegExp(r'^[a-f0-9]{64}$').hasMatch)) {
          final key = jsonEncode([info.length, info.hashes]);
          (_available[key] ??= []).add(id);
        }
      } on StateError {
        // Missing local data can be recovered from the remote backup.
      }
    }
  }

  Future<String> restore(Object? value, LoadBlock? load) async {
    if (load != null && value is Map) {
      final matches = _available[jsonEncode([value['length'], value['blocks']])];
      if (matches != null && matches.isNotEmpty) return matches.removeLast();
    }
    final id = DocumentStorage.createId();
    created.add(id);
    var standard = true;
    var previous = _size;
    Stream<List<int>> verified() async* {
      await for (final bytes in restoreDocument(value, load)) {
        if (previous != _size || bytes.length > _size) standard = false;
        previous = bytes.length;
        yield bytes;
      }
    }
    await DocumentStorage.writeStream(id, verified());
    if (standard && value is Map) {
      await DocumentStorage.backupInfo(id, _key, hashes: List<String>.from(value['blocks']));
    }
    return id;
  }
}

/// Only files with a ReadCon content address can become cleanup candidates.
/// Track the first observation of an unused file, not its creation date.
class BackupInventory {
  final names = <String>{};
  final used = <String>{};
  final files = <String, String>{};
  final tags = <String, String>{};
  static final _blob = RegExp(r'^ReadCon-(block|audio)-[a-f0-9]{64}\.json$');
  int manifests = 0;
  bool ambiguous = false;

  void add(Map file) {
    final name = file['name'] as String;
    names.add(name);
    if (name == 'ReadCon-backup.json') {
      manifests++;
    } else if (_blob.hasMatch(name) && file['id'] is String) {
      final id = file['id'] as String;
      files[id] = name;
      if (file['eTag'] is String) tags[id] = file['eTag'];
    } else if (name.toLowerCase().endsWith('.json')) {
      ambiguous = true;
    }
  }

  Map<String, int> unused(Map<String, dynamic> previous, int now) {
    if (manifests != 1 || ambiguous) return {};
    return {
      for (final entry in files.entries)
        if (!used.contains(entry.value))
          entry.key: previous[entry.key] is int ? previous[entry.key] as int : now,
    };
  }
}

class PortableFile {
  const PortableFile(this.id);
  final String id;
}

Future<Uint8List> portableBytes(Map<String,dynamic> payload) async {
  final out = BytesBuilder(copy:false);
  final encoder = JsonUtf8Encoder();
  void json(Object? value) => out.add(encoder.convert(value));
  final books = payload['books'] as List;
  final metadata = Map.of(payload)..remove('books');
  final header = encoder.convert(metadata);
  out.add(header.sublist(0,header.length-1));
  if (metadata.isNotEmpty) out.addByte(44);
  out.add(utf8.encode('"books":['));
  for (var i=0;i<books.length;i++) {
    if (i>0) out.addByte(44);
    out.addByte(123);
    var first = true;
    for (final entry in (books[i] as Map).entries) {
      if (!first) out.addByte(44);
      first=false;
      json(entry.key);
      out.addByte(58);
      final value = entry.value;
      if (value is PortableFile) {
        out.addByte(34);
        await for (final part in base64.encoder.bind(DocumentStorage.blocks(value.id))) {
          out.add(ascii.encode(part));
        }
        out.addByte(34);
      } else {
        json(value);
      }
    }
    out.addByte(125);
  }
  out.add(utf8.encode(']}'));
  return out.takeBytes();
}

class CloudJsonCache {
  final _cache = <String, ({String source, List<String> hashes, int length})>{};
  final _slice = Stopwatch()..start();

  void retainKeys(Set<String> keys) => _cache.removeWhere((key, _) => !keys.contains(key));

  Future<Map<String, dynamic>> put(String key, String source, CloudWriter save) async {
    const size = 3 * DocumentStorage.chunkSize;
    final previous = _cache[key];
    final warm = previous != null && previous.source == source;
    Uint8List? bytes;
    Uint8List chunk(int start, int end) =>
        Uint8List.sublistView(bytes ??= utf8.encode(source), start, end);
    final length = warm ? previous.length : (bytes = utf8.encode(source)).length;
    final hashes = <String>[];
    for (var offset = 0; offset < length; offset += size) {
      if (_slice.elapsedMilliseconds >= 8) {
        await Future<void>.delayed(Duration.zero);
        _slice.reset();
      }
      final start = offset;
      final end = start + size > length ? length : start + size;
      final hash = warm ? previous.hashes[hashes.length] :
          sha256.convert(chunk(start, end)).toString();
      await save(hash, () async => chunk(start, end));
      hashes.add(hash);
    }
    _cache[key] = (source: source, hashes: hashes, length: length);
    return {'blocks': hashes, 'length': length};
  }

  static Future<Map<String, dynamic>> restore(Object? ref, LoadBlock read) async {
    if (ref is! Map) throw FormatException(appMessages.invalidDocumentReference);
    return jsonDecode(await utf8.decoder.bind(restoreDocument(ref, read)).join())
        as Map<String, dynamic>;
  }
}
