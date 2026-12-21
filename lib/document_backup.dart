import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'document_storage.dart';

typedef SaveBlock = Future<void> Function(String hash, Uint8List bytes);
typedef LoadBlock = Future<String> Function(String hash);

/// Local exports retain their self-contained schema. Cloud manifests refer
/// to immutable blocks, published before the provider's main JSON file.
Future<Object> backupDocument(String id, SaveBlock? save) async {
  final stream = DocumentStorage.blocks(id);
  if (save == null) return base64.encoder.bind(stream).join();
  final hashes = <String>[];
  var length = 0;
  await for (final bytes in stream) {
    final hash = sha256.convert(bytes).toString();
    await save(hash, bytes);
    hashes.add(hash);
    length += bytes.length;
  }
  if (length == 0) throw const FormatException('Documento vazio.');
  return {'blocks': hashes, 'length': length};
}

Stream<List<int>> restoreDocument(Object? value, LoadBlock? load) async* {
  if (value is String && value.isNotEmpty) {
    yield base64Decode(value);
    return;
  }
  if (load == null || value is! Map || value['blocks'] is! List ||
      value['length'] is! int || (value['blocks'] as List).isEmpty) {
    throw const FormatException('Referência de documento inválida.');
  }
  var remaining = value['length'] as int;
  for (final hash in value['blocks'] as List) {
    if (hash is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(hash)) {
      throw const FormatException('Identificador de bloco inválido.');
    }
    final payload = jsonDecode(await load(hash));
    final bytes = base64Decode(payload['data'] as String);
    if (bytes.isEmpty || bytes.length > remaining ||
        sha256.convert(bytes).toString() != hash) {
      throw const FormatException('Bloco de documento corrompido.');
    }
    remaining -= bytes.length;
    yield bytes;
  }
  if (remaining != 0) throw const FormatException('Documento incompleto.');
}
