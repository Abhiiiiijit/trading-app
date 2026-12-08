import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/error/failures.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';
import 'package:trading_app/features/portfolio/domain/entities/order_side.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';
import 'package:trading_app/features/portfolio/domain/services/order_validator.dart';

void main() {
  Quote quote(String price) => Quote(
    symbol: 'TCS',
    lastPrice: Money.parse(price),
    previousClose: Money.parse(price),
    direction: TickDirection.unchanged,
    sequence: 1,
  );

  group('parseQuantity', () {
    String? error(String input) =>
        OrderValidator.parseQuantity(input).failureOrNull?.message;

    test('accepts whole numbers', () {
      expect(OrderValidator.parseQuantity('10').valueOrNull, 10);
      expect(OrderValidator.parseQuantity(' 007 ').valueOrNull, 7);
      expect(OrderValidator.parseQuantity('100000').valueOrNull, 100000);
    });

    test('rejects empty, fractional, negative, zero and junk', () {
      expect(error(''), 'Enter a quantity');
      expect(error('   '), 'Enter a quantity');
      expect(error('2.5'), 'Quantity must be a whole number');
      expect(error('1,5'), 'Quantity must be a whole number');
      expect(error('3.'), 'Quantity must be a whole number');
      expect(error('-3'), 'Quantity must be at least 1');
      expect(error('0'), 'Quantity must be at least 1');
      expect(error('000'), 'Quantity must be at least 1');
      expect(error('abc'), 'Enter a valid number');
      expect(error('1e3'), 'Enter a valid number');
      expect(error('.'), 'Enter a valid number');
    });

    test('rejects quantities above the per-order maximum', () {
      expect(error('100001'), 'Maximum 1,00,000 shares per order');
      expect(
        error('99999999999999999999999'),
        'Maximum 1,00,000 shares per order',
      );
    });
  });

  group('check', () {
    test('buy within balance is valid and reports the value', () {
      final check = OrderValidator.check(
        side: OrderSide.buy,
        rawQuantity: '10',
        quote: quote('3812.05'),
        portfolio: Portfolio.initial(),
      );
      expect(check.isValid, isTrue);
      expect(check.value, Money.parse('38120.50'));
    });

    test('buy above balance is blocked with the shortfall', () {
      final check = OrderValidator.check(
        side: OrderSide.buy,
        rawQuantity: '300',
        quote: quote('3812.05'),
        portfolio: Portfolio.initial(),
      );
      final failure = check.failure! as InsufficientFundsFailure;
      expect(failure.shortfall, Money.parse('143615.00'));
      expect(failure.message, 'Insufficient funds: need ₹1,43,615.00 more');
      expect(check.value, Money.parse('1143615.00')); // still shown
    });

    test('buy of exactly the whole balance is allowed', () {
      final check = OrderValidator.check(
        side: OrderSide.buy,
        rawQuantity: '2',
        quote: quote('500000.00'),
        portfolio: Portfolio.initial(),
      );
      expect(check.isValid, isTrue);
    });

    test('sell is limited to the quantity held', () {
      final portfolio = Portfolio(
        balance: Money.zero,
        holdings: {
          'TCS': Holding(
            symbol: 'TCS',
            quantity: 5,
            investedAmount: Money.fromRupees(100),
          ),
        },
      );
      expect(
        OrderValidator.check(
          side: OrderSide.sell,
          rawQuantity: '5',
          quote: quote('10.00'),
          portfolio: portfolio,
        ).isValid,
        isTrue,
      );
      expect(
        OrderValidator.check(
          side: OrderSide.sell,
          rawQuantity: '6',
          quote: quote('10.00'),
          portfolio: portfolio,
        ).failure!.message,
        'You can sell at most 5 TCS',
      );
      expect(
        OrderValidator.check(
          side: OrderSide.sell,
          rawQuantity: '1',
          quote: quote('10.00'),
          portfolio: Portfolio.initial(),
        ).failure!.message,
        "You don't hold any TCS",
      );
    });

    test('maxQuantity uses whole affordable shares or the held quantity', () {
      expect(
        OrderValidator.maxQuantity(
          side: OrderSide.buy,
          quote: quote('3812.05'),
          portfolio: Portfolio.initial(),
        ),
        262,
      );
      expect(
        OrderValidator.maxQuantity(
          side: OrderSide.buy,
          quote: quote('1.00'),
          portfolio: Portfolio.initial(),
        ),
        OrderValidator.maxQuantityPerOrder,
      );
      expect(
        OrderValidator.maxQuantity(
          side: OrderSide.sell,
          quote: quote('1.00'),
          portfolio: Portfolio.initial(),
        ),
        0,
      );
    });
  });
}
