import 'package:trading_app/core/utils/id_generator.dart';

/// Deterministic ids: PREFIX-1, PREFIX-2, …
class SequentialIdGenerator implements IdGenerator {
  int _next = 0;

  @override
  String next(String prefix) => '$prefix-${++_next}';
}
