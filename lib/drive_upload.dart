import 'dart:convert';
import 'dart:typed_data';

import 'l10n/active_messages.dart';

// 5 MiB is a multiple of Google Drive's 256 KiB and OneDrive's 320 KiB.
// This controls individual requests, never the total size of the backup.
const driveChunkSize = 5 * 1024 * 1024;

const driveMultipartBoundary = 'readcon_drive_json_7d8c4b';

Uint8List? googleDriveMultipart(String metadata, Uint8List media) {
  if (media.length > 4500000) return null;
  final body = BytesBuilder(copy: false)
    ..add(utf8.encode(
      '--$driveMultipartBoundary\r\n'
      'Content-Type: application/json; charset=UTF-8\r\n\r\n'
      '$metadata\r\n'
      '--$driveMultipartBoundary\r\n'
      'Content-Type: application/json\r\n\r\n',
    ))
    ..add(media)
    ..add(utf8.encode('\r\n--$driveMultipartBoundary--\r\n'));
  return body.takeBytes();
}

Future<void> uploadDrivePairs<T>(
  Iterable<T> items,
  Future<void> Function(T item) send,
) async {
  final batch = <Future<void>>[];
  for (final item in items) {
    batch.add(Future<void>.sync(() => send(item)));
    if (batch.length == 2) {
      await Future.wait(batch);
      batch.clear();
    }
  }
  if (batch.isNotEmpty) await Future.wait(batch);
}

enum DriveProvider { google, microsoft }

typedef DriveChunkResponse = ({int status, String body, String? range});

Future<Map<String, dynamic>> uploadDriveChunks(
  Uint8List bytes,
  DriveProvider provider,
  Future<DriveChunkResponse> Function(Uint8List chunk, String contentRange) put,
) async {
  var start = 0;
  var stalls = 0;
  while (start < bytes.length) {
    final end = (start + driveChunkSize).clamp(0, bytes.length);
    final response = await put(
      Uint8List.sublistView(bytes, start, end),
      'bytes $start-${end - 1}/${bytes.length}',
    );
    if (response.status == 200 || response.status == 201) {
      final result = jsonDecode(response.body);
      if (end != bytes.length ||
          result is! Map<String, dynamic> ||
          result['id'] is! String) {
        throw FormatException(appMessages.invalidUploadAck);
      }
      return result;
    }

    // Resume only from the position acknowledged by the remote session.
    int? next;
    if (provider == DriveProvider.google && response.status == 308) {
      final match = RegExp(r'^bytes=0-([0-9]+)$')
          .firstMatch(response.range ?? '');
      if (match != null) next = int.parse(match[1]!) + 1;
      if ((response.range == null || next == start) && stalls < 3) {
        stalls++;
        continue;
      }
    } else if (provider == DriveProvider.microsoft && response.status == 202) {
      final ranges = jsonDecode(response.body)['nextExpectedRanges'];
      if (ranges is List && ranges.isNotEmpty && ranges.first is String) {
        next = int.tryParse((ranges.first as String).split('-').first);
      }
    } else {
      throw Exception(appMessages.backupUploadFailure(response.status));
    }
    if (next == null || next <= start || next > end || next >= bytes.length) {
      throw FormatException(
        appMessages.missingUploadAck,
      );
    }
    stalls = 0;
    start = next;
  }
  throw FormatException(appMessages.emptyBackup);
}
