import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'document_storage.dart';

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
    throw const FormatException('Documento vazio.');
  }
  final count = audio ? 1 : (info.length + blockSize - 1) ~/ blockSize;
  final cached =
      info.hashes.length == count &&
      info.hashes.every(RegExp(r'^[a-f0-9]{64}$').hasMatch);
  final hashes = <String>[];
  for (var i = 0; i < count; i++) {
    final offset = i * blockSize;
    final length = audio
        ? info.length
        : (info.length - offset).clamp(0, blockSize).toInt();
    Future<Uint8List> read() async {
      final bytes = Uint8List(length);
      if (await DocumentStorage.readRange(id, bytes, offset, length) !=
          length) {
        throw const FormatException('Documento incompleto.');
      }
      return bytes;
    }

    if (cached) {
      final hash = info.hashes[i];
      await save(hash, () async {
        final bytes = await read();
        if (sha256.convert(bytes).toString() != hash) {
          throw const FormatException('Conteúdo local alterado.');
        }
        return bytes;
      });
      hashes.add(hash);
    } else {
      final bytes = await read();
      final hash = sha256.convert(bytes).toString();
      await save(hash, () async => bytes);
      hashes.add(hash);
    }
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
    throw const FormatException('Referência de documento inválida.');
  }
  var remaining = value['length'] as int;
  for (final hash in value['blocks'] as List) {
    if (hash is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(hash)) {
      throw const FormatException('Identificador de bloco inválido.');
    }
    final payload = jsonDecode(await load(hash));
    final bytes = base64Decode(payload['data'] as String);
    if (bytes.isEmpty ||
        bytes.length > remaining ||
        sha256.convert(bytes).toString() != hash) {
      throw const FormatException('Bloco de documento corrompido.');
    }
    remaining -= bytes.length;
    yield bytes;
  }
  if (remaining != 0) throw const FormatException('Documento incompleto.');
}
