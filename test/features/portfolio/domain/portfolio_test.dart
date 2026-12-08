import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/domain/entities/order_side.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';

void main() {
  final at = DateTime(2026, 12, 8, 10);
  var seq = 0;

  Portfolio trade(
    Portfolio p,
    OrderSide side,
    int quantity,
    String price, {
    String symbol = 'TCS',
  }) => p
      .execute(
        orderId: 'O${++seq}',
        symbol: symbol,
        side: side,
        quantity: quantity,
        price: Money.parse(price),
        placedAt: at,
      )
      .$1;

  test('starts with ₹10,00,000 and nothing held', () {
    final p = Portfolio.initial();
    expect(p.balance, Money.fromRupees(1000000));
    expect(p.holdings, isEmpty);
    expect(p.orders, isEmpty);
  });

  test('buy deducts qty × price and creates a holding', () {
    final p = trade(Portfolio.initial(), OrderSide.buy, 10, '2945.35');
    expect(p.balance, Money.parse('970546.50'));
    final h = p.holdings['TCS']!;
    expect(h.quantity, 10);
    expect(h.investedAmount, Money.parse('29453.50'));
    expect(h.averagePrice, Money.parse('2945.35'));
    expect(p.orders.single.balanceAfter, p.balance);
  });

  test('repeated buys produce the exact weighted average', () {
    var p = trade(Portfolio.initial(), OrderSide.buy, 1, '100.10');
    p = trade(p, OrderSide.buy, 2, '100.25');
    // invested 300.60 over 3 shares → avg 100.20 exactly
    expect(p.holdings['TCS']!.investedAmount, Money.parse('300.60'));
    expect(p.holdings['TCS']!.averagePrice, Money.parse('100.20'));
    // 1,000,000 − 300.60 with no drift
    expect(p.balance, Money.parse('999699.40'));
  });

  test(
    'average is rounded only for display, the invested total stays exact',
    () {
      var p = trade(Portfolio.initial(), OrderSide.buy, 1, '10.00');
      p = trade(p, OrderSide.buy, 2, '10.05');
      expect(p.holdings['TCS']!.investedAmount, Money.parse('30.10'));
      expect(p.holdings['TCS']!.averagePrice, Money.parse('10.03')); // 10.0333…
    },
  );

  test('partial sell credits proceeds, keeps the average, records P&L', () {
    var p = trade(Portfolio.initial(), OrderSide.buy, 10, '100.00');
    p = trade(p, OrderSide.sell, 4, '110.00');
    final h = p.holdings['TCS']!;
    expect(h.quantity, 6);
    expect(h.averagePrice, Money.parse('100.00'));
    expect(h.investedAmount, Money.parse('600.00'));
    expect(p.orders.first.realizedPnl, Money.parse('40.00'));
    expect(p.balance, Money.parse('999440.00')); // −1000 + 440
  });

  test('selling everything removes the holding', () {
    var p = trade(Portfolio.initial(), OrderSide.buy, 3, '333.35');
    p = trade(p, OrderSide.sell, 3, '300.00');
    expect(p.holdings.containsKey('TCS'), isFalse);
    expect(p.orders.first.realizedPnl, Money.parse('-100.05'));
    expect(p.balance, Money.parse('999899.95'));
  });

  test('orders are kept newest first', () {
    var p = trade(Portfolio.initial(), OrderSide.buy, 1, '1.00');
    p = trade(p, OrderSide.buy, 1, '2.00', symbol: 'ITC');
    expect(p.orders.map((o) => o.symbol), ['ITC', 'TCS']);
  });

  test('refuses to overdraw or oversell', () {
    expect(
      () => trade(Portfolio.initial(), OrderSide.buy, 1, '1000000.01'),
      throwsStateError,
    );
    expect(
      () => trade(Portfolio.initial(), OrderSide.sell, 1, '1.00'),
      throwsStateError,
    );
  });
}
