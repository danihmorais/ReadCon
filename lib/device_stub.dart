import 'pen_probe.dart';

import 'dart:typed_data';

String deviceValue(String key) => '';
bool saveDeviceValue(String key, String value) => false;
String notificationStatus() => 'unsupported';
Future<String> setReminder(String time) async => 'error';
void vibrateReview() {}

Future<String> shareCsv(String name, String csv) async => 'download';
void consumeFiles(Future<void> Function(String, Uint8List) receive) {}
bool recordDeviceReview(bool finished) => false;

void Function() observePenEvents(PenObserver record) => () {};

void Function() observePenHover(PenHoverButton shortcut) => () {};
