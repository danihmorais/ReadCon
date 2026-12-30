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

@JS('readconCardCommand')
external void _command(JSObject host, JSString open, JSString close);

void command(Object element, String open, String close) =>
    _command(element as JSObject, open.toJS, close.toJS);

@JS('readconCardEditorTheme')
external void _theme(JSObject host, JSString ink, JSString surface);

void themeCardEditor(Object element, String ink, String surface) =>
    _theme(element as JSObject, ink.toJS, surface.toJS);
