import 'dart:async';

class DriveSchedule {
  static const key = 'readcon_google_drive_interval_seconds';
  static const oneDriveKey = 'readcon_onedrive_interval_seconds';
  static const options = [0, 6, 30, 60, 300, 900, 1800, 3600];

  static int seconds(int? value) => options.contains(value) ? value! : 60;

  Timer? _timer;

  bool _position = false;

  void schedule(int? interval, void Function() sync, {
    bool startup = false,
    bool positionOnly = false,
    bool Function()? busy,
  }) {
    final delay = seconds(interval);
    if (delay == 0) return;
    if (_timer != null) {
      if (!_position || positionOnly || delay >= 300) return;
      cancel();
    }
    _position = positionOnly;
    void run() {
      if (busy?.call() == true) {
        _timer = Timer(const Duration(seconds: 3), run);
        return;
      }
      _timer = null;
      sync();
    }
    _timer = Timer(Duration(seconds: startup ? 6 : positionOnly && delay < 300 ? 300 : delay), run);
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
