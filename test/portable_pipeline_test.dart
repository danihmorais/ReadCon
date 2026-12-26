import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_shim.dart';
import 'package:readcon/document_backup.dart';
import 'package:readcon/document_storage.dart';
import 'package:readcon/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  DocumentStorage.useFactoryForTesting(newIdbFactoryMemory());
  test('startup shares pending work and retries after errors', () async {
    var calls = 0;
    final start = PdfStartup(() async {
      if (++calls == 1) throw StateError('test');
    });
    final a = start.ready();
    expect(start.ready(), same(a));
    await expectLater(a, throwsStateError);
    await start.ready();
    expect(calls, 2);
  });
  test(
    'streamed portable JSON round trips unicode, original and derivative',
    () async {
      final bytes = Uint8List(3 * DocumentStorage.chunkSize + 1)..last = 17;
      final id = DocumentStorage.createId();
      await DocumentStorage.writeBytes(id, bytes);
      final result = jsonDecode(
        utf8.decode(
          await portableBytes({
            'schema': 2,
            'books': [
              {
                'name': 'São "A"',
                'documentBytes': PortableFile(id),
                'pdfOutputBytes': PortableFile(id),
              },
              {},
            ],
          }),
        ),
      );
      expect(result['books'][0]['name'], 'São "A"');
      expect(result['books'][0]['documentBytes'], base64Encode(bytes));
      expect(result['books'][0]['pdfOutputBytes'], base64Encode(bytes));
      expect(result['books'][1], isEmpty);
    },
  );
  test('two uploads overlap, preserve order and drain on failure', () async {
    final bytes = Uint8List(6 * DocumentStorage.chunkSize + 1)..last = 5;
    final id = DocumentStorage.createId();
    await DocumentStorage.writeBytes(id, bytes);
    var active = 0, peak = 0;
    final pair = Completer<void>();
    final manifest = await backupStoredFile(id, (hash, read) async {
      active++;
      if (active > peak) peak = active;
      if (active == 2 && !pair.isCompleted) pair.complete();
      await pair.future.timeout(const Duration(seconds: 5));
      active--;
    }) as Map;
    expect(peak, 2);
    expect(manifest['blocks'], hasLength(3));
    expect(manifest['blocks'].first, isNot(manifest['blocks'].last));
    var calls = 0;
    await expectLater(
      backupStoredFile(id, (hash, read) async {
        if (++calls == 1) throw StateError('offline');
        active++;
        await Future<void>.delayed(Duration.zero);
        active--;
      }),
      throwsStateError,
    );
    expect(active, 0);
    expect(calls, 2);
  });
}
