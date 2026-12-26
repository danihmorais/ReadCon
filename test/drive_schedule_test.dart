import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/drive_schedule.dart';

void main() {
  testWidgets('position waits longer, edits win and contacts delay sync', (tester) async {
    final schedule = DriveSchedule();
    var calls = 0;
    var busy = true;
    void sync() => calls++;
    schedule.schedule(6, sync, positionOnly: true);
    await tester.pump(const Duration(minutes: 4));
    expect(calls, 0);
    schedule.schedule(6, sync, busy: () => busy);
    await tester.pump(const Duration(seconds: 6));
    expect(calls, 0);
    busy = false;
    await tester.pump(const Duration(seconds: 3));
    expect(calls, 1);
  });

  testWidgets('OneDrive and Google keep independent deadlines', (tester) async {
    expect(DriveSchedule.oneDriveKey, isNot(DriveSchedule.key));
    final google = DriveSchedule();
    final one = DriveSchedule();
    final calls = <String>[];
    google.schedule(30, () => calls.add('google'));
    one.schedule(60, () => calls.add('one'));
    await tester.pump(const Duration(seconds: 30));
    expect(calls, ['google']);
    google.cancel();
    await tester.pump(const Duration(seconds: 30));
    expect(calls, ['google', 'one']);
  });

  testWidgets('continuous edits share the first deadline', (tester) async {
    final schedule = DriveSchedule();
    var calls = 0;
    void sync() => calls++;
    schedule.schedule(null, sync);
    await tester.pump(const Duration(seconds: 50));
    schedule.schedule(null, sync);
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 1);
    await tester.pump(const Duration(minutes: 5));
    expect(calls, 1);
    schedule.schedule(30, sync);
    await tester.pump(const Duration(seconds: 30));
    expect(calls, 2);
  });

  testWidgets('manual mode suppresses startup and edits', (tester) async {
    final schedule = DriveSchedule();
    var calls = 0;
    void sync() => calls++;
    schedule.schedule(60, sync);
    schedule.cancel();
    schedule.schedule(0, sync, startup: true);
    schedule.schedule(0, sync);
    await tester.pump(const Duration(hours: 2));
    expect(calls, 0);
    schedule.schedule(900, sync, startup: true);
    await tester.pump(const Duration(seconds: 6));
    expect(calls, 1);
  });
}
