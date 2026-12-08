import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/utils/serial_task_queue.dart';

void main() {
  test('runs tasks one at a time in submission order', () async {
    final queue = SerialTaskQueue();
    final log = <String>[];
    final first = Completer<void>();

    final a = queue.run(() async {
      log.add('a start');
      await first.future;
      log.add('a end');
    });
    final b = queue.run(() async => log.add('b'));

    await Future<void>.delayed(Duration.zero);
    expect(log, ['a start']); // b waits for a
    first.complete();
    await Future.wait([a, b]);
    expect(log, ['a start', 'a end', 'b']);
  });

  test('a failing task does not block later ones', () async {
    final queue = SerialTaskQueue();
    final failed = queue.run<void>(() async => throw StateError('boom'));
    final next = queue.run(() async => 42);
    await expectLater(failed, throwsStateError);
    expect(await next, 42);
  });
}
