import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/error/failures.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/core/utils/clock.dart';
import 'package:trading_app/features/market/data/datasources/stock_universe_local_datasource.dart';
import 'package:trading_app/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app/features/portfolio/data/datasources/portfolio_local_datasource.dart';
import 'package:trading_app/features/portfolio/data/repositories/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/domain/entities/order_side.dart';
import 'package:trading_app/features/portfolio/domain/usecases/portfolio_usecases.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/manual_feed.dart';

class _FixedClock implements Clock {
  @override
  DateTime now() => DateTime(2026, 12, 8, 14, 32, 5);
}

void main() {
  late ManualFeed feed;
  late PortfolioRepositoryImpl portfolio;
  late PlaceMarketOrder place;

  setUp(() {
    feed = ManualFeed();
    final market = MarketRepositoryImpl(
      feed: feed,
      universe: const StockUniverseLocalDataSource(),
    )..start();
    portfolio = PortfolioRepositoryImpl(
      local: PortfolioLocalDataSource(InMemoryKeyValueStore()),
    );
    place = PlaceMarketOrder(
      market: market,
      portfolio: portfolio,
      clock: _FixedClock(),
      ids: SequentialIdGenerator(),
    );
  });

  test('executes at the LTP at the moment of submission', () async {
    feed.push('RELIANCE', 295000); // the form showed 2,950.00 …
    feed.push('RELIANCE', 295105); // … but the price moved before submit

    final order = (await place(
      const PlaceOrderParams(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 10,
      ),
    )).valueOrNull!;

    expect(order.price, Money.parse('2951.05'));
    expect(order.value, Money.parse('29510.50'));
    expect(order.id, 'ORD-1');
    expect(order.placedAt, DateTime(2026, 12, 8, 14, 32, 5));
    expect(portfolio.portfolio.balance, Money.parse('970489.50'));
    expect(portfolio.portfolio.holdings['RELIANCE']!.quantity, 10);
  });

  test('re-validates at submission: a price jump can block the buy', () async {
    // 262 × 3,812.05 fits in ₹10,00,000 …
    const params = PlaceOrderParams(
      symbol: 'TCS',
      side: OrderSide.buy,
      quantity: 262,
    );
    feed.push('TCS', 390000); // … but not at 3,900.00
    final result = await place(params);
    expect(result.failureOrNull, isA<InsufficientFundsFailure>());
    expect(portfolio.portfolio.orders, isEmpty);
  });

  test('blocks selling more than held', () async {
    final result = await place(
      const PlaceOrderParams(symbol: 'TCS', side: OrderSide.sell, quantity: 1),
    );
    expect(result.failureOrNull, isA<InsufficientHoldingFailure>());
  });

  test('fails for a symbol without a price', () async {
    final result = await place(
      const PlaceOrderParams(symbol: 'NOPE', side: OrderSide.buy, quantity: 1),
    );
    expect(result.failureOrNull, isA<PriceUnavailableFailure>());
  });

  test('buy then sell to zero removes the holding', () async {
    await place(
      const PlaceOrderParams(symbol: 'ITC', side: OrderSide.buy, quantity: 5),
    );
    await place(
      const PlaceOrderParams(symbol: 'ITC', side: OrderSide.sell, quantity: 5),
    );
    expect(portfolio.portfolio.holdings, isEmpty);
    expect(portfolio.portfolio.balance, Money.fromRupees(1000000));
    expect(portfolio.portfolio.orders, hasLength(2));
  });
}
