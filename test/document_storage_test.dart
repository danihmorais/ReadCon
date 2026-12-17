import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_shim.dart';
import 'package:readcon/document_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  DocumentStorage.useFactoryForTesting(newIdbFactoryMemory());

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
