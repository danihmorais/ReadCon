import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'reader_archive.dart';
import 'l10n/storage_failure.dart';
import 'archive_client.dart' as local;

@JS('Worker')
extension type _Worker._(JSObject _) implements JSObject {
  external _Worker(JSString url);
  external set onmessage(JSFunction callback);
  external set onerror(JSFunction callback);
  external set onmessageerror(JSFunction callback);
  external void postMessage(JSArray<JSString> data);
  external void terminate();
}

extension type _Event(JSObject _) implements JSObject {
  external JSArray<JSAny?> get data;
}

// One worker per open archive. A missing worker (e.g. an older offline
// installation) falls back to the same range reader in the current isolate.
class ArchiveClient {
  ArchiveClient(this.id) {
    try {
      final worker = _worker = _Worker('archive_worker.js'.toJS);
      worker.onmessage = ((_Event event) {
        final message = event.data.toDart;
        final pending = _requests.remove((message.first as JSString).toDart);
        if (message[1] == null) {
          final detail = (message[2] as JSString).toDart;
          final failure = StorageFailure.values
              .where((item) => detail == 'Bad state: ${item.name}' ||
                  detail == 'FormatException: ${item.name}')
              .firstOrNull;
          pending?.completeError(FormatException(failure?.message ?? detail));
        } else {
          pending?.complete(message[1]);
        }
      }).toJS;
      worker.onerror = worker.onmessageerror = ((JSAny? _) => _stop()).toJS;
    } catch (_) {
      _stop();
    }
  }

  final String id;
  late final _local = local.ArchiveClient(id);
  _Worker? _worker;
  final _requests = <String, Completer<JSAny?>>{};
  var _next = 0;
  bool _closed = false;

  Future<JSAny?> _request(String kind, [String name = '']) async {
    if (_closed) throw StateError(StorageFailure.archiveClosed.message);
    final worker = _worker;
    if (worker == null) return null;
    final key = (++_next).toString();
    final pending = _requests[key] = Completer<JSAny?>();
    try {
      worker.postMessage([key.toJS, id.toJS, kind.toJS, name.toJS].toJS);
    } catch (_) {
      _stop();
    }
    final value = await pending.future;
    if (_closed) throw StateError(StorageFailure.archiveClosed.message);
    return value;
  }

  Future<EpubBook> epubBook() async {
    try {
      final value = await _request('epubBook');
      if (value != null) return EpubBook.decode((value as JSString).toDart);
    } catch (_) {
      if (_closed) rethrow;
    }
    return _local.epubBook();
  }

  Future<String> epub() async {
    final result = await _request('epub');
    if (result == null) return _local.epub();
    return (result as JSString).toDart;
  }

  Future<List<String>> comics() async {
    final result = await _request('cbz');
    if (result == null) return _local.comics();
    return (result as JSArray<JSString>).toDart.map((v) => v.toDart).toList();
  }

  Future<Uint8List> bytes(String name) async {
    final result = await _request('page', name);
    if (result == null) return _local.bytes(name);
    return (result as JSUint8Array).toDart;
  }

  void _stop() {
    _worker?.terminate();
    _worker = null;
    for (final request in _requests.values) {
      request.complete(null);
    }
    _requests.clear();
  }

  void dispose() {
    _closed = true;
    _stop();
  }
}
