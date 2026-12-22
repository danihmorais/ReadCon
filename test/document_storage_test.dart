import 'dart:typed_data';
import 'dart:convert';
import 'package:readcon/document_backup.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_shim.dart';
import 'package:readcon/document_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  DocumentStorage.useFactoryForTesting(newIdbFactoryMemory());

  test('cleanup excludes referenced files, duplicate manifests and unknown data', () {
    final block = 'ReadCon-block-${'a' * 64}.json';
    final audio = 'ReadCon-audio-${'b' * 64}.json';
    final index = BackupInventory()
      ..add({'name': 'ReadCon-backup.json'})
      ..add({'id': '1', 'name': block})
      ..add({'id': '2', 'name': audio});
    index.used.add(block);
    expect(index.unused({'1': 1}, 42), {'2': 42});
    expect(index.unused({'2': 42}, 99), {'2': 42});
    index.add({'name': 'ReadCon-backup.json'});
    expect(index.unused({'2': 42}, 99), isEmpty);
    index.manifests = 1;
    index.add({'name': 'another-backup.json'});
    expect(index.unused({'2': 42}, 99), isEmpty);
  });

  test('reuse is single-owner, persists after download, and rejects stale hashes', () async {
    final id = DocumentStorage.createId();
    final bytes = Uint8List.fromList([1, 2, 3]);
    await DocumentStorage.writeBytes(id, bytes);
    final manifest = await backupStoredFile(id, (_, _) async {});
    var transfers = 0;
    Future<String> load(String hash) async {
      transfers++;
      return jsonEncode({'data': base64Encode(bytes)});
    }
    final restore = RestoreDocuments();
    await restore.index([id, id]);
    expect(await restore.restore(manifest, load), id);
    expect(restore.created, isEmpty);
    final copy = await restore.restore(manifest, load);
    expect(copy, isNot(id));
    expect(transfers, 1);
    await DocumentStorage.writeBytes(id, Uint8List.fromList([4, 5, 6]));
    final target = Uint8List(1);
    await DocumentStorage.readRange(id, target, 0, 1);
    expect(target.first, 4);
    final next = RestoreDocuments();
    await next.index([copy, id]);
    expect(await next.restore(manifest, load), copy);
    expect(transfers, 1);
    await DocumentStorage.delete(copy);
    await DocumentStorage.delete(id);
  });

  test('stores large documents in chunks and reads ranges across boundaries', () async {
    final id = DocumentStorage.createId();
    final source = Uint8List.fromList(
      List<int>.generate(
        DocumentStorage.chunkSize * 2 + 37,
        (index) => index % 251,
      ),
    );

    await DocumentStorage.writeStream(
      id,
      Stream<List<int>>.fromIterable([
        source.sublist(0, 400000),
        source.sublist(400000, 1700000),
        source.sublist(1700000),
      ]),
    );

    expect(await DocumentStorage.length(id), source.length);

    final start = DocumentStorage.chunkSize - 13;
    final target = Uint8List(43);
    final count = await DocumentStorage.readRange(
      id,
      target,
      start,
      target.length,
    );

    expect(count, target.length);
    expect(target, source.sublist(start, start + target.length));
    expect(await DocumentStorage.readAll(id), source);

    await DocumentStorage.delete(id);
    await expectLater(DocumentStorage.length(id), throwsA(isA<StateError>()));
  });

  test('aborts a streamed write when the configured limit is exceeded', () async {
    final id = DocumentStorage.createId();
    final source = Uint8List(1024 * 1024);

    await expectLater(
      DocumentStorage.writeStream(
        id,
        Stream<List<int>>.value(source),
        maxBytes: 1024,
      ),
      throwsA(isA<FormatException>()),
    );
    await expectLater(DocumentStorage.length(id), throwsA(isA<StateError>()));
  });
}
