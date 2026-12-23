import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/sync/sync_scheduler.dart';

void main() {
  test('syncs on start, every 15 minutes, and when the connection returns', () {
    fakeAsync((async) {
      var runs = 0;
      final online = StreamController<bool>();
      final scheduler = SyncScheduler(run: () async => runs++, online: online.stream)..start();
      async.flushMicrotasks();
      expect(runs, 1);
      async.elapse(const Duration(minutes: 31));
      expect(runs, 3);
      online.add(true); // already online: not a return
      async.flushMicrotasks();
      expect(runs, 3);
      online.add(false);
      online.add(true);
      async.flushMicrotasks();
      expect(runs, 4);
      scheduler.dispose();
      async.elapse(const Duration(hours: 1));
      expect(runs, 4);
      online.close();
    });
  });

  test('a failing run does not stop the schedule', () {
    fakeAsync((async) {
      var runs = 0;
      final scheduler = SyncScheduler(run: () async {
        runs++;
        throw StateError('boom');
      }, online: const Stream.empty())
        ..start();
      async.elapse(const Duration(minutes: 16));
      expect(runs, 2);
      scheduler.dispose();
    });
  });
}
