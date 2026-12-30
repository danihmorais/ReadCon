import 'l10n/active_messages.dart';
import 'pen_probe.dart';

import 'dart:typed_data';
import 'dart:js_interop';

@JS('readConBackupOnly')
external bool? get _backupOnly;

bool get browserBackupOnly => _backupOnly == true;

@JS('readConReturnToInstall')
external void _returnToInstallation();

void returnToInstallation() => _returnToInstallation();

@JS('readconDevice')
external _Device? get _device;

@JS('window.readconGoogle')
external _ReadConGoogle? get _readConGoogle;

extension type _ReadConGoogle(JSObject _) implements JSObject {
  external bool setConsent(String choice);
}

bool analyticsAvailable() => _readConGoogle != null;
bool setAnalyticsConsent(String choice) =>
    _readConGoogle?.setConsent(choice) ?? false;

extension type _Device(JSObject _) implements JSObject {
  external String read(String key);
  external bool write(String key, String value);
  external void vibrate();
  external JSPromise<JSAny?> narrate(String text, String language);
  external void controlVoice(String action, double value);
  external bool recordReview(bool finished);
  external JSPromise<JSString> share(String name, String csv);
  external JSPromise<JSUint8Array?> pickAnkiBytes();
  external void consume(JSFunction handler);
  external String permission();
  external JSPromise<JSString> requestNotifications();
  external JSPromise<JSString> reminder(String time);
}

String deviceValue(String key) => _device?.read(key) ?? '';
bool saveDeviceValue(String key, String value) =>
    _device?.write(key, value) ?? false;
String notificationStatus() => _device?.permission() ?? 'unsupported';
Future<String> requestNotifications() async {
  final device = _device;
  if (device == null) return 'unsupported';
  try {
    return (await device.requestNotifications().toDart).toDart;
  } catch (_) {
    return 'error';
  }
}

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

Future<Uint8List?> pickAnkiBytes() async {
  final device = _device;
  if (device == null) throw StateError(appMessages.filePickerUnavailable);
  return (await device.pickAnkiBytes().toDart)?.toDart;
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
  external String get type;
  external JSObject? get relatedTarget;
  external String? get pointerType;
  external int get button;
  external int get buttons;
  external double? get pressure;
  external double get clientX;
  external double get clientY;
  external void preventDefault();
}

void Function() observePenHover(PenHoverButton shortcut) {
  const types = [
    'pointermove',
    'pointerrawupdate',
    'pointerdown',
    'pointerup',
    'pointercancel',
    'pointerout',
    'mousemove',
    'mouseup',
    'contextmenu',
  ];
  final listener = ((_BrowserPointer event) {
    if (event.type == 'contextmenu') {
      if (shortcut.pressed) event.preventDefault();
      return;
    }
    final mouse = event.type.startsWith('mouse');
    if (mouse ? !shortcut.tracking : event.pointerType != 'pen') return;
    if (event.type == 'pointerout' && event.relatedTarget != null) return;
    shortcut.observe(
      event.type,
      event.button,
      event.buttons,
      event.pressure,
      event.clientX,
      event.clientY,
    );
    if (!mouse &&
        shortcut.pressed &&
        (event.button == 2 || event.buttons & 2 != 0)) {
      event.preventDefault();
    }
  }).toJS;
  final blur = (() => shortcut.finish()).toJS;
  for (final type in types) {
    _listenPointer(type, listener, true);
  }
  _listenPointer('blur', blur, false);
  return () {
    for (final type in types) {
      _unlistenPointer(type, listener, true);
    }
    _unlistenPointer('blur', blur, false);
  };
}

@JS('navigator.maxTouchPoints')
external int? get _maxTouchPoints;

bool get hasTouchScreen => (_maxTouchPoints ?? 0) > 0;

Future<void> narrateText(String text, String language) async {
  await _device!.narrate(text, language).toDart;
}

void controlVoice(String action, [double value = 0]) =>
    _device?.controlVoice(action, value);

@JS('readconPush')
external _BulletinPush? get _push;

extension type _BulletinPush(JSObject _) implements JSObject {
  external JSPromise<JSString> configure(bool enabled);
  external JSPromise<JSString> study(String value);
  external void progress(String completed, int review);
}

bool bulletinPushAvailable() => _push != null;

Future<String> setBulletinPush(bool enabled) async {
  try {
    final push = _push;
    if (push != null) return (await push.configure(enabled).toDart).toDart;
  } catch (_) {
    return 'error';
  }
  return 'unsupported';
}

Future<String> setStudyPush(String value) async {
  try {
    final push = _push;
    if (push != null) return (await push.study(value).toDart).toDart;
  } catch (_) {
    return 'error';
  }
  return 'unsupported';
}

void studyProgress(String completed, int review) {
  try {
    _push?.progress(completed, review);
  } catch (_) {
    return;
  }
}

@JS('readconDevice.landscape')
external JSPromise<JSAny?> _landscapeLock(bool enabled);

Future<void> readerLandscape(bool enabled) async {
  await _landscapeLock(enabled).toDart;
}

@JS('readconLock.settings')
external void openAppLockSettings();
