import 'dart:async';

import 'package:attendance/core/utils/offline_writes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => SyncTracker.queuedWrites = 0);

  test('returns right away when the write completes in time', () async {
    await Future<void>.value().queueOffline();
    expect(SyncTracker.queuedWrites, 0);
  });

  test('rethrows an error that arrives in time', () async {
    final failing = Future<void>.error(Exception('denied'));
    await expectLater(failing.queueOffline(), throwsException);
  });

  test('stops waiting, counts the write as queued, then clears it', () async {
    final completer = Completer<void>();
    await completer.future.queueOffline(wait: const Duration(milliseconds: 20));
    expect(SyncTracker.queuedWrites, 1);

    completer.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(SyncTracker.queuedWrites, 0);
  });
}