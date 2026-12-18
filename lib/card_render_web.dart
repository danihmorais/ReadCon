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
@JS('readconPhoto')
external JSPromise<JSString> _photo();
Future<String> takeCardPhoto() async => (await _photo().toDart).toDart;
@JS('readconCache')
external JSPromise<JSNumber> _cache(JSBoolean clear);
Future<int> cardCache(bool clear) async =>
    (await _cache(clear.toJS).toDart).toDartInt;
