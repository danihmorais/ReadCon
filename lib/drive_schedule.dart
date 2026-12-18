import 'dart:async';

class DriveSchedule {
  static const key = 'readcon_google_drive_interval_seconds';
  static const oneDriveKey = 'readcon_onedrive_interval_seconds';
  static const options = [0, 6, 30, 60, 300, 900, 1800, 3600];

  static int seconds(int? value) => options.contains(value) ? value! : 60;

  Timer? _timer;

  void schedule(int? interval, void Function() sync, {bool startup = false}) {
    final delay = seconds(interval);
    if (delay == 0 || _timer != null) return;
    _timer = Timer(Duration(seconds: startup ? 6 : delay), () {
      _timer = null;
      sync();
    });
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
