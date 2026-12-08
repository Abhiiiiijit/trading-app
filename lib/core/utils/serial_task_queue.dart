/// Runs async tasks one at a time, in the order they were submitted.
///
/// Used to keep storage writes ordered so an older snapshot can never
/// overwrite a newer one.
final class SerialTaskQueue {
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() task) {
    final result = _tail.then((_) => task());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}
