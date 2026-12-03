import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('refresh_lock_test');
  });

  tearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  test('blocks another isolate until the holder releases the lock', () async {
    final path = '${directory.path}/session.lock';
    late int releasedAt;
    late Future<int> otherIsolateEnteredAt;

    await FileRefreshLock(path).run(() async {
      otherIsolateEnteredAt = Isolate.run(
        () =>
            FileRefreshLock(path)
                .run(() async => DateTime.now().microsecondsSinceEpoch),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
      releasedAt = DateTime.now().microsecondsSinceEpoch;
    });

    expect(await otherIsolateEnteredAt, greaterThanOrEqualTo(releasedAt));
    expect(File(path).existsSync(), isFalse);
  });

  test('takes over a lock abandoned by a stopped isolate', () async {
    final path = '${directory.path}/session.lock';
    final abandoned = File(path)..writeAsStringSync('someone-else');
    abandoned.setLastModifiedSync(
      DateTime.now().subtract(const Duration(minutes: 1)),
    );
    final lock = FileRefreshLock(path, waitLimit: const Duration(seconds: 5));

    final stopwatch = Stopwatch()..start();
    expect(await lock.run(() async => 'ran'), 'ran');
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 1)));
  });

  test('runs the action when the lock cannot be taken in time', () async {
    final path = '${directory.path}/session.lock';
    File(path).writeAsStringSync('held');
    final lock = FileRefreshLock(
      path,
      waitLimit: const Duration(milliseconds: 150),
    );

    expect(await lock.run(() async => 'ran anyway'), 'ran anyway');
    expect(File(path).readAsStringSync(), 'held');
  });

  test('runs at once when the lock directory cannot be used', () async {
    final blocker = File('${directory.path}/not-a-directory')
      ..writeAsStringSync('');
    final lock = FileRefreshLock('${blocker.path}/session.lock');

    final stopwatch = Stopwatch()..start();
    expect(await lock.run(() async => 'ran'), 'ran');
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 1)));
  });
}
