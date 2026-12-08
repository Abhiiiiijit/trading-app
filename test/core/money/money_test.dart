import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/rounding.dart';

void main() {
  group('Money.parse', () {
    test('parses rupees and paise exactly', () {
      expect(Money.parse('2945.35').paise, 294535);
      expect(Money.parse('0.05').paise, 5);
      expect(Money.parse('12.5').paise, 1250);
      expect(Money.parse('7').paise, 700);
      expect(Money.parse('-3.10').paise, -310);
    });

    test('rejects malformed input', () {
      for (final input in ['', 'abc', '1.234', '1,000', '--1', '.5']) {
        expect(() => Money.parse(input), throwsFormatException, reason: input);
      }
    });
  });

  group('arithmetic', () {
    test('has no floating point drift', () {
      // 0.1 + 0.2 != 0.3 with doubles; with paise it is exact.
      final sum = Money.parse('0.10') + Money.parse('0.20');
      expect(sum, Money.parse('0.30'));

      var total = Money.zero;
      for (var i = 0; i < 1000; i++) {
        total += Money.parse('0.10');
      }
      expect(total, Money.fromRupees(100));
    });

    test('times multiplies by a quantity exactly', () {
      expect(Money.parse('2945.35').times(7), Money.parse('20617.45'));
    });

    test('dividedBy rounds half up to the nearest paisa', () {
      expect(Money.fromPaise(10).dividedBy(3), Money.fromPaise(3));
      expect(Money.fromPaise(20).dividedBy(3), Money.fromPaise(7));
      expect(Money.fromPaise(-20).dividedBy(3), Money.fromPaise(-7));
      expect(Money.fromPaise(15).dividedBy(10), Money.fromPaise(2));
    });

    test('scaled applies a ratio with a single rounding', () {
      // invested 1000.00 for 3 shares, selling 1 → cost 333.33
      expect(Money.fromRupees(1000).scaled(1, 3), Money.parse('333.33'));
    });

    test('wholeUnitsOf returns affordable whole quantity', () {
      expect(Money.fromRupees(1000).wholeUnitsOf(Money.parse('333.34')), 2);
      expect(Money.fromRupees(1000).wholeUnitsOf(Money.zero), 0);
      expect(Money.fromRupees(-5).wholeUnitsOf(Money.fromRupees(1)), 0);
    });

    test('comparison and sum', () {
      expect(Money.fromRupees(2) > Money.fromRupees(1), isTrue);
      expect(
        Money.sum([Money.fromPaise(5), Money.fromPaise(10)]),
        Money.fromPaise(15),
      );
    });
  });

  group('divideRoundHalfUp', () {
    test('rounds away from zero at .5', () {
      expect(divideRoundHalfUp(5, 2), 3);
      expect(divideRoundHalfUp(-5, 2), -3);
      expect(divideRoundHalfUp(4, 3), 1);
      expect(divideRoundHalfUp(5, -2), -3);
    });

    test('throws on division by zero', () {
      expect(() => divideRoundHalfUp(1, 0), throwsArgumentError);
    });
  });
}
