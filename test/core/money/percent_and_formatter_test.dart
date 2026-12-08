import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/money_formatter.dart';
import 'package:trading_app/core/money/percent.dart';

void main() {
  group('Percent.ratio', () {
    test('computes basis points with half-up rounding', () {
      // 12.40 / 2932.95 = 0.42278 %
      final p = Percent.ratio(Money.parse('12.40'), Money.parse('2932.95'));
      expect(p.basisPoints, 42);
    });

    test('negative and zero base', () {
      expect(
        Percent.ratio(Money.parse('-8.15'), Money.parse('3820.20')).basisPoints,
        -21,
      );
      expect(Percent.ratio(Money.fromRupees(5), Money.zero), Percent.zero);
    });
  });

  group('MoneyFormatter', () {
    test('groups digits the Indian way', () {
      expect(MoneyFormatter.groupIndian(0), '0');
      expect(MoneyFormatter.groupIndian(999), '999');
      expect(MoneyFormatter.groupIndian(1000), '1,000');
      expect(MoneyFormatter.groupIndian(123456), '1,23,456');
      expect(MoneyFormatter.groupIndian(12345678), '1,23,45,678');
    });

    test('formats money', () {
      expect(MoneyFormatter.format(Money.parse('123456.75')), '₹1,23,456.75');
      expect(MoneyFormatter.format(Money.parse('-12.4')), '-₹12.40');
      expect(
        MoneyFormatter.format(Money.parse('12.4'), signed: true),
        '+₹12.40',
      );
      expect(MoneyFormatter.format(Money.zero, signed: true), '₹0.00');
      expect(MoneyFormatter.price(Money.parse('2945.35')), '2,945.35');
    });

    test('formats percent', () {
      expect(
        MoneyFormatter.percent(const Percent.fromBasisPoints(42)),
        '+0.42%',
      );
      expect(
        MoneyFormatter.percent(const Percent.fromBasisPoints(-105)),
        '-1.05%',
      );
      expect(MoneyFormatter.percent(Percent.zero), '0.00%');
      expect(
        MoneyFormatter.percent(const Percent.fromBasisPoints(123456)),
        '+1,234.56%',
      );
    });

    test('formats quantity', () {
      expect(MoneyFormatter.quantity(100000), '1,00,000');
    });
  });
}
