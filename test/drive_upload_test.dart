import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/drive_upload.dart';

void main() {
  test('Google retries missing and stationary acknowledgements', () async {
    final offsets = <int>[];
    await uploadDriveChunks(Uint8List(12), DriveProvider.google, (part, _) async {
      offsets.add(part.offsetInBytes);
      if (offsets.length == 4) {
        return (status: 200, body: '{"id":"ok"}', range: null);
      }
      return (status: 308, body: '', range: offsets.length == 1 ? null : 'bytes=0-5');
    });
    expect(offsets, [0, 0, 6, 6]);
  });

  test('small Google uploads keep metadata and UTF-8 JSON in one request', () {
    final metadata = jsonEncode({'name': 'ReadCon-backup.json', 'parents': ['appDataFolder']});
    final media = utf8.encode(jsonEncode({'title': 'Revisão de amanhã'}));
    final body = utf8.decode(googleDriveMultipart(metadata, media)!);
    final parts = body.split('--$driveMultipartBoundary');
    expect(parts, hasLength(4));
    expect(parts[1], endsWith('\r\n\r\n$metadata\r\n'));
    expect(parts[2], endsWith('\r\n\r\n${utf8.decode(media)}\r\n'));
    expect(parts.last, '--\r\n');
    expect(googleDriveMultipart('{}', Uint8List(driveChunkSize)), isNull);
  });

  test('layer uploads limit concurrency and finish the last odd item', () async {
    var running = 0;
    var peak = 0;
    final sent = <int>[];
    await uploadDrivePairs([1, 2, 3, 4, 5], (item) async {
      running++;
      if (running > peak) peak = running;
      await Future<void>.delayed(Duration.zero);
      sent.add(item);
      running--;
    });
    expect(peak, 2);
    expect(sent, [1, 2, 3, 4, 5]);
  });

  test('a failed pair drains its sibling and stops the next batch', () async {
    final sent = <int>[];
    await expectLater(uploadDrivePairs([1, 2, 3], (item) async {
      if (item == 1) throw StateError('offline');
      await Future<void>.delayed(Duration.zero);
      sent.add(item);
    }), throwsStateError);
    expect(sent, [2]);
  });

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
