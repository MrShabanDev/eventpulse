import 'dart:async';

import 'package:eventpulse/core/utils/serialized_task_queue.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cleanup runs only after an in-flight token save finishes', () async {
    final queue = SerializedTaskQueue();
    final gate = Completer<void>();
    final events = <String>[];
    final save = queue.run(() async {
      events.add('save started');
      await gate.future;
      events.add('save finished');
    });
    final clear = queue.run(() async => events.add('clear'));
    await Future<void>.delayed(Duration.zero);
    expect(events, ['save started']);
    gate.complete();
    await Future.wait([save, clear]);
    expect(events, ['save started', 'save finished', 'clear']);
  });

  test('a failed write is reported and does not block later cleanup', () async {
    final queue = SerializedTaskQueue();
    final first = queue.run(() async => throw StateError('synthetic failure'));
    var cleared = false;
    final second = queue.run(() async { cleared = true; });
    await expectLater(first, throwsStateError);
    await second;
    expect(cleared, isTrue);
  });
}
