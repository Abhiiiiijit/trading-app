/// Runs async tasks one at a time, in the order they were submitted.
///
/// Used to keep storage writes ordered so an older snapshot can never
/// overwrite a newer one.
final class SerialTaskQueue {
  Future<void>? _tail;

  Future<T> run<T>(Future<T> Function() task) {
    // Start immediately when idle (in the caller's zone); otherwise chain.
    final previous = _tail;
    final result = previous == null
        ? Future.sync(task)
        : previous.then((_) => task());
    final tail = result.then<void>((_) {}, onError: (Object _) {});
    _tail = tail;
    tail.whenComplete(() {
      if (identical(_tail, tail)) _tail = null;
    });
    return result;
  }
}
