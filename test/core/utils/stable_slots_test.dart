import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/utils/stable_slots.dart';

void main() {
  test('starts in rank order', () {
    expect(stableSlots(<String>[], ['A', 'B', 'C']), ['A', 'B', 'C']);
  });

  test('keeps places when the ranking reshuffles', () {
    expect(stableSlots(['A', 'B', 'C'], ['C', 'A', 'B']), ['A', 'B', 'C']);
  });

  test('a newcomer takes the slot of the stock that left', () {
    expect(stableSlots(['A', 'B', 'C', 'D'], ['D', 'E', 'A', 'C']), [
      'A',
      'E',
      'C',
      'D',
    ]);
  });

  test('grows at the end and closes gaps when there are fewer', () {
    expect(stableSlots(['A', 'B'], ['C', 'B', 'A']), ['A', 'B', 'C']);
    expect(stableSlots(['A', 'B', 'C'], ['C']), ['C']);
  });
}
