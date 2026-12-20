import 'dart:convert';
import 'dart:typed_data';

// 5 MiB is a multiple of Google Drive's 256 KiB and OneDrive's 320 KiB.
// This controls individual requests, never the total size of the backup.
const driveChunkSize = 5 * 1024 * 1024;

enum DriveProvider { google, microsoft }

typedef DriveChunkResponse = ({int status, String body, String? range});

Future<Map<String, dynamic>> uploadDriveChunks(
  Uint8List bytes,
  DriveProvider provider,
  Future<DriveChunkResponse> Function(Uint8List chunk, String contentRange) put,
) async {
  var start = 0;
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
        throw const FormatException('Confirmação de backup inválida.');
      }
      return result;
    }

    // Resume only from the position acknowledged by the remote session.
    int? next;
    if (provider == DriveProvider.google && response.status == 308) {
      final match = RegExp(r'^bytes=0-([0-9]+)$')
          .firstMatch(response.range ?? '');
      if (match != null) next = int.parse(match[1]!) + 1;
    } else if (provider == DriveProvider.microsoft && response.status == 202) {
      final ranges = jsonDecode(response.body)['nextExpectedRanges'];
      if (ranges is List && ranges.isNotEmpty && ranges.first is String) {
        next = int.tryParse((ranges.first as String).split('-').first);
      }
    } else {
      throw Exception('Falha no envio do backup (HTTP ${response.status}).');
    }
    if (next == null || next <= start || next > end || next >= bytes.length) {
      throw const FormatException(
        'O servidor não confirmou o avanço do envio.',
      );
    }
    start = next;
  }
  throw const FormatException('Backup vazio.');
}
