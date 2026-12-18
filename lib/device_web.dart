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
