Future<String> checkForPwaUpdate() async => 'unavailable';

Future<bool> activatePwaUpdate() async => false;

Future<bool> isPwaUpdateAvailable() async => false;

String pwaInstallMode() => 'installed';
Future<bool> installPwa() async => false;
String pwaUpdateProgress() => 'unavailable';
void finishPwaInstall() {}
