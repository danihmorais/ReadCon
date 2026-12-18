import 'dart:js_interop';

@JS('readconRender')
external void _render(
  JSObject element,
  JSString text,
  JSBoolean math,
  JSNumber size,
);

void renderBlock(Object element, String text, bool math, double size) =>
    _render(element as JSObject, text.toJS, math.toJS, size.toJS);
