import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/drive_upload.dart';

void main() {
  for (final provider in DriveProvider.values) {
    test(
      '${provider.name} transfers a backup above 8 MiB without gaps',
      () async {
        final bytes = utf8.encode(
          jsonEncode({
            'books': [
              {'documentBytes': 'x' * (7 * 1024 * 1024)},
            ],
            'notebooks': {'text': 'á' * (2 * 1024 * 1024)},
          }),
        );
        var offset = 0;
        var count = 0;
        final result = await uploadDriveChunks(bytes, provider, (
          part,
          range,
        ) async {
          expect(part.length, lessThanOrEqualTo(driveChunkSize));
          expect(
            range,
            'bytes $offset-${offset + part.length - 1}/${bytes.length}',
          );
          expect(part.offsetInBytes, bytes.offsetInBytes + offset);
          expect(part.first, bytes[offset]);
          count++;
          // A partial acknowledgement must not cause skipped bytes.
          offset += count == 1 ? driveChunkSize ~/ 2 : part.length;
          if (offset == bytes.length) {
            return (status: 201, body: '{"id":"backup"}', range: null);
          }
          if (provider == DriveProvider.google) {
            return (status: 308, body: '', range: 'bytes=0-${offset - 1}');
          }
          return (
            status: 202,
            body: '{"nextExpectedRanges":["$offset-"]}',
            range: null,
          );
        });
        expect(result['id'], 'backup');
        expect(count, 3);
        expect(offset, bytes.length);
      },
    );

    test('${provider.name} rejects premature completion', () async {
      await expectLater(
        uploadDriveChunks(
          Uint8List(driveChunkSize + 1),
          provider,
          (_, _) async =>
              (status: 200, body: '{"id":"incomplete"}', range: null),
        ),
        throwsFormatException,
      );
    });

    test('${provider.name} stops on a stalled session', () async {
      await expectLater(
        uploadDriveChunks(
          Uint8List(12),
          provider,
          (_, _) async => provider == DriveProvider.google
              ? (status: 308, body: '', range: null)
              : (
                  status: 202,
                  body: '{"nextExpectedRanges":["0-"]}',
                  range: null,
                ),
        ),
        throwsFormatException,
      );
    });
  }
}
