import 'pen_probe.dart';

import 'dart:typed_data';

bool get browserBackupOnly => false;
void returnToInstallation() {}

String deviceValue(String key) => '';
bool saveDeviceValue(String key, String value) => false;
Future<String> requestNotifications() async => 'unsupported';
String notificationStatus() => 'unsupported';
Future<String> setReminder(String time) async => 'error';
void vibrateReview() {}

Future<String> shareCsv(String name, String csv) async => 'download';
Future<Uint8List?> pickAnkiBytes() async => null;
void consumeFiles(Future<void> Function(String, Uint8List) receive) {}
bool recordDeviceReview(bool finished) => false;
bool analyticsAvailable() => false;
bool setAnalyticsConsent(String choice) => false;

void Function() observePenHover(PenHoverButton shortcut) => () {};

bool get hasTouchScreen => false;

Future<void> narrateText(String text, String language) async {}
void controlVoice(String action, [double value = 0]) {}

bool bulletinPushAvailable() => false;
Future<String> setBulletinPush(bool enabled) async => 'unsupported';

Future<String> setStudyPush(String value) async => 'unsupported';
void studyProgress(String completed, int review) {}

Future<void> readerLandscape(bool enabled) async {}

void openAppLockSettings() {}
