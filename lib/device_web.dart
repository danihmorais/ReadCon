import 'dart:typed_data';
import 'dart:js_interop';

@JS('readconDevice')
external _Device? get _device;

extension type _Device(JSObject _) implements JSObject {
  external String read(String key);
  external bool write(String key, String value);
  external void vibrate();
  external bool recordReview(bool finished);
  external JSPromise<JSString> share(String name, String csv);
  external void consume(JSFunction handler);
  external String permission();
  external JSPromise<JSString> reminder(String time);
}

String deviceValue(String key) => _device?.read(key) ?? '';
bool saveDeviceValue(String key, String value) =>
    _device?.write(key, value) ?? false;
String notificationStatus() => _device?.permission() ?? 'unsupported';
Future<String> setReminder(String time) async {
  final device = _device;
  if (device == null) return 'error';
  return (await device.reminder(time).toDart).toDart;
}

void vibrateReview() => _device?.vibrate();

Future<String> shareCsv(String name, String csv) async {
  final device = _device;
  if (device == null) return 'download';
  return (await device.share(name, csv).toDart).toDart;
}

void consumeFiles(Future<void> Function(String, Uint8List) receive) {
  _device?.consume(
    ((JSString name, JSUint8Array data) => receive(
      name.toDart,
      data.toDart,
    ).toJS).toJS,
  );
}

bool recordDeviceReview(bool finished) =>
    _device?.recordReview(finished) ?? false;

@JS('window.addEventListener')
external void _listenPointer(String type, JSFunction listener, bool capture);
@JS('window.removeEventListener')
external void _unlistenPointer(String type, JSFunction listener, bool capture);

extension type _BrowserPointer(JSObject _) implements JSObject {
  external String get pointerType;
  external int get buttons;
}

// Observe original events only while the diagnostic dialog is open.
void Function() observePenButtons(void Function(int) record) {
  const types = ['pointerdown', 'pointermove', 'pointerup', 'pointercancel'];
  final listener = ((_BrowserPointer event) {
    if (event.pointerType == 'pen') record(event.buttons);
  }).toJS;
  for (final type in types) {
    _listenPointer(type, listener, true);
  }
  return () {
    for (final type in types) {
      _unlistenPointer(type, listener, true);
    }
  };
}
