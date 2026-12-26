import 'dart:js_interop';

@JS('readconNotebook')
external void _mount(JSObject frame, JSString config, JSFunction notify);

void mountNotebook(Object frame, String config, void Function(String) receive) {
  _mount(
    frame as JSObject,
    config.toJS,
    ((JSString s) => receive(s.toDart)).toJS,
  );
}

@JS('readconNotebookFlush')
external void _flushNotebook(JSObject frame);
void flushNotebook(Object frame) => _flushNotebook(frame as JSObject);

@JS('readconNotebookEnabled')
external void _enabled(JSObject frame, JSBoolean enabled);
void enableNotebook(Object frame, bool enabled) =>
    _enabled(frame as JSObject, enabled.toJS);

@JS('readconGemini')
external void _geminiFrame(
  JSObject frame,
  JSString config,
  JSFunction link,
  JSFunction materials,
);

void mountGemini(
  Object frame,
  String config,
  Future<bool> Function(String) link,
  Future<String> Function() materials,
) {
  _geminiFrame(
    frame as JSObject,
    config.toJS,
    ((JSString id) => link(id.toDart).then((ok) => ok.toJS).toJS).toJS,
    (() => materials().then((value) => value.toJS).toJS).toJS,
  );
}
