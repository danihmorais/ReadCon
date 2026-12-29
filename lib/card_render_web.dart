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
@JS('readconWatchCardSelection')
external void _watchSelection(JSObject host, JSFunction onSelection);

void watchCardSelection(Object element, void Function(String)? listener) {
  if (listener == null) return;
  _watchSelection(element as JSObject, ((JSString text) => listener(text.toDart)).toJS);
}

@JS('readconPhoto')
external JSPromise<JSString> _photo();
Future<String> takeCardPhoto() async => (await _photo().toDart).toDart;
@JS('readconCache')
external JSPromise<JSNumber> _cache(JSBoolean clear);
Future<int> cardCache(bool clear) async =>
    (await _cache(clear.toJS).toDart).toDartInt;

@JS('readconRender')
external void _inline(
  JSObject element, JSString text, JSBoolean math, JSNumber size,
  JSFunction measure, JSString color,
);

void renderInlineFormula(Object element, String text, double size, int color,
    void Function(double, double) measure) {
  final css = '#${(color & 0xffffff).toRadixString(16).padLeft(6, '0')}';
  _inline(element as JSObject, text.toJS, true.toJS, size.toJS,
      ((JSNumber width, JSNumber height) =>
          measure(width.toDartDouble, height.toDartDouble)).toJS, css.toJS);
}
