import 'dart:js_interop';

import 'package:idb_shim/idb_shim.dart';
import 'package:readcon/archive_client.dart';
import 'package:readcon/document_storage.dart';

@JS('onmessage')
external set receive(JSFunction callback);
@JS('postMessage')
external void send(JSArray<JSAny?> response);

extension type _Event(JSObject _) implements JSObject {
  external JSArray<JSString> get data;
}

void main() {
  DocumentStorage.useFactory(idbFactoryWebWorker);
  ArchiveClient? client;
  receive = ((_Event event) {
    final request = event.data.toDart;
    final key = request[0];
    client ??= ArchiveClient(request[1].toDart);
    () async {
      try {
        final JSAny value = switch (request[2].toDart) {
          'epubBook' => (await client!.epubBook()).encode().toJS,
          'epub' => (await client!.epub()).toJS,
          'cbz' => (await client!.comics()).map((s) => s.toJS).toList().toJS,
          _ => (await client!.bytes(request[3].toDart)).toJS,
        };
        send(<JSAny?>[key, value].toJS);
      } catch (error) {
        send(<JSAny?>[key, null, error.toString().toJS].toJS);
      }
    }();
  }).toJS;
}
