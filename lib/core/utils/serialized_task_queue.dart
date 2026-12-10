/// Serializes related async writes while preserving each caller's own error.
/// A failed task does not prevent later cleanup tasks from running.
class SerializedTaskQueue {
  Future<void> _tail = Future<void>.value();

  Future<void> run(Future<void> Function() task) {
    final result = _tail.then((_) => task());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }
}
