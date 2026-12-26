import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/serial_tasks.dart';

void main() {
  test('sync requests arriving during upload run after it finishes', () async {
    final sync = SerialTasks();
    final uploading = Completer<void>();
    final release = Completer<void>();
    final sent = <String>[];
    var revision = 1;
    final first = sync.run(() async {
      sent.add('Google $revision');
      uploading.complete();
      await release.future;
    });
    await uploading.future;
    revision++;
    final other = sync.run(() async => sent.add('OneDrive $revision'));
    final retry = sync.run(() async => sent.add('Google $revision'));
    await Future<void>.delayed(Duration.zero);
    expect(sent, ['Google 1']);
    release.complete();
    await Future.wait([first, other, retry]);
    expect(sent, ['Google 1', 'OneDrive 2', 'Google 2']);
  });

  test('a pending or completed edit invalidates an earlier download', () async {
    final writes = SerialTasks();
    final before = await writes.checkpoint();
    final release = Completer<void>();
    final edit = writes.run(() => release.future);
    expect(writes.isCurrent(before), isFalse);
    final after = writes.checkpoint();
    final second = writes.run(() async {});
    release.complete();
    await Future.wait([edit, second]);
    expect(writes.isCurrent(before), isFalse);
    expect(writes.isCurrent(await after), isTrue);
  });

  test(
    'a failed request reports its error and releases the next one',
    () async {
      final queue = SerialTasks();
      final failure = queue.run(() async => throw StateError('offline'));
      var completed = false;
      final retry = queue.run(() async {
        completed = true;
      });
      await expectLater(failure, throwsStateError);
      await retry;
      expect(completed, isTrue);
    },
  );
}
