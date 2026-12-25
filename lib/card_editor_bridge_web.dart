import 'dart:js_interop';

@JS('readconCardEditor')
external void _render(JSObject host, JSString source, JSFunction onInput);

@JS('readconCardEditorUpdate')
external void _update(JSObject host, JSString source);

void renderCardEditor(
  Object element,
  String source,
  void Function(String) onInput,
) {
  _render(
    element as JSObject,
    source.toJS,
    ((JSString value) => onInput(value.toDart)).toJS,
  );
}

void updateCardEditor(Object element, String source) =>
    _update(element as JSObject, source.toJS);
