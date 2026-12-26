import 'dart:js_interop';

import 'l10n/active_messages.dart';

@JS('window.open')
external _ExternalSearchWindow? _openExternalSearchWindow(
  JSString url,
  JSString target,
  JSString features,
);

@JS()
extension type _ExternalSearchWindow(JSObject _) implements JSObject {
  external _ExternalSearchLocation get location;
  external _ExternalSearchDocument get document;
  external bool get closed;
  external set opener(JSAny? value);
  external void close();
}

@JS()
extension type _ExternalSearchLocation(JSObject _) implements JSObject {
  external set href(JSString value);
}

@JS()
extension type _ExternalSearchDocument(JSObject _) implements JSObject {
  external set title(JSString value);
  external _ExternalSearchBody? get body;
}

@JS()
extension type _ExternalSearchBody(JSObject _) implements JSObject {
  external set textContent(JSString value);
}

dynamic openExternalSearchWindow() {
  final window = _openExternalSearchWindow(
    'about:blank'.toJS,
    '_blank'.toJS,
    'popup,width=1040,height=820,resizable=yes,scrollbars=yes'.toJS,
  );
  if (window == null) return null;

  window.opener = null;
  window.document.title = 'ReadCon - ${appMessages.search}'.toJS;
  window.document.body?.textContent = appMessages.preparingSearch.toJS;
  return window;
}

bool navigateExternalSearchWindow(dynamic window, String url) {
  if (window == null) return false;
  try {
    final target = window as _ExternalSearchWindow;
    if (target.closed) return false;
    target.location.href = url.toJS;
    return true;
  } catch (_) {
    return false;
  }
}

void closeExternalSearchWindow(dynamic window) {
  if (window == null) return;
  try {
    (window as _ExternalSearchWindow).close();
  } catch (_) {}
}
