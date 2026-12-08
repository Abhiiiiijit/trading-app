import 'dart:math';

/// Generates unique identifiers for watchlists and orders.
abstract interface class IdGenerator {
  String next(String prefix);
}

/// Time-ordered ids such as `ORD-LZ3K9Q2-7F3A`.
final class TimeBasedIdGenerator implements IdGenerator {
  TimeBasedIdGenerator({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  int _lastMicros = 0;

  @override
  String next(String prefix) {
    var micros = DateTime.now().microsecondsSinceEpoch;
    if (micros <= _lastMicros) micros = _lastMicros + 1;
    _lastMicros = micros;
    final time = micros.toRadixString(36).toUpperCase();
    final suffix = _random
        .nextInt(36 * 36 * 36 * 36)
        .toRadixString(36)
        .toUpperCase()
        .padLeft(4, '0');
    return '$prefix-$time-$suffix';
  }
}
