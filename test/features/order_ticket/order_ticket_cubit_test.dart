import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/error/failures.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/core/utils/clock.dart';
import 'package:trading_app/features/market/data/datasources/stock_universe_local_datasource.dart';
import 'package:trading_app/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app/features/market/domain/usecases/market_usecases.dart';
import 'package:trading_app/features/order_ticket/presentation/cubit/order_ticket_cubit.dart';
import 'package:trading_app/features/portfolio/data/datasources/portfolio_local_datasource.dart';
import 'package:trading_app/features/portfolio/data/repositories/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/domain/entities/order_side.dart';
import 'package:trading_app/features/portfolio/domain/usecases/portfolio_usecases.dart';

import '../../helpers/fakes.dart';
import '../../helpers/manual_feed.dart';

void main() {
  late ManualFeed feed;
  late MarketRepositoryImpl market;
  late PortfolioRepositoryImpl portfolio;

  setUp(() {
    feed = ManualFeed();
    market = MarketRepositoryImpl(
      feed: feed,
      universe: const StockUniverseLocalDataSource(),
    )..start();
    portfolio = PortfolioRepositoryImpl(
      local: PortfolioLocalDataSource(InMemoryKeyValueStore()),
    );
  });

  OrderTicketCubit open(String symbol, {OrderSide side = OrderSide.buy}) =>
      OrderTicketCubit(
        stock: GetStock(market)(symbol).valueOrNull!,
        side: side,
        getLatestQuote: GetLatestQuote(market),
        watchSymbolQuote: WatchSymbolQuote(market),
        getPortfolio: GetPortfolio(portfolio),
        watchPortfolio: WatchPortfolio(portfolio),
        checkOrder: const CheckOrder(),
        getMaxQuantity: const GetMaxOrderQuantity(),
        placeOrder: PlaceMarketOrder(
          market: market,
          portfolio: portfolio,
          clock: const SystemClock(),
          ids: SequentialIdGenerator(),
        ),
      );

  test('pre-fills the stock and shows the live LTP', () {
    final cubit = open('INFY');
    expect(cubit.state.stock.symbol, 'INFY');
    expect(cubit.state.quote.lastPrice, Money.parse('1532.70'));
    feed.push('INFY', 153500);
    expect(cubit.state.quote.lastPrice, Money.parse('1535.00'));
    cubit.close();
  });

  test('projected value follows the live LTP', () {
    final cubit = open('INFY')..quantityChanged('10');
    expect(cubit.state.estimatedValue, Money.parse('15327.00'));
    feed.push('INFY', 154000);
    expect(cubit.state.estimatedValue, Money.parse('15400.00'));
    cubit.close();
  });

  test('a price rise can turn a valid buy into insufficient funds', () {
    final cubit = open('TCS')..quantityChanged('262'); // 262 × 3,812.05
    expect(cubit.state.canSubmit, isTrue);
    feed.push('TCS', 390000);
    expect(cubit.state.canSubmit, isFalse);
    expect(cubit.state.check.failure, isA<InsufficientFundsFailure>());
    expect(cubit.state.errorText, startsWith('Insufficient funds'));
    cubit.close();
  });

  test('invalid quantities block submit with inline errors', () async {
    final cubit = open('TCS');
    expect(cubit.state.errorText, isNull); // untouched form shows no error
    await cubit.submit();
    expect(cubit.state.errorText, 'Enter a quantity');
    for (final (input, message) in [
      ('2.5', 'Quantity must be a whole number'),
      ('-1', 'Quantity must be at least 1'),
      ('0', 'Quantity must be at least 1'),
    ]) {
      cubit.quantityChanged(input);
      expect(cubit.state.errorText, message);
      expect(cubit.state.canSubmit, isFalse);
    }
    await cubit.submit();
    expect(portfolio.portfolio.orders, isEmpty);
    await cubit.close();
  });

  test('sell more than held is blocked', () {
    final cubit = open('TCS', side: OrderSide.sell)..quantityChanged('1');
    expect(cubit.state.errorText, "You don't hold any TCS");
    cubit.close();
  });

  test('+, − and MAX', () {
    final cubit = open('TCS')
      ..increment()
      ..increment();
    expect(cubit.state.quantityInput, '2');
    cubit.decrement();
    expect(cubit.state.quantityInput, '1');
    cubit.decrement();
    expect(cubit.state.quantityInput, '1');
    cubit.fillMax();
    expect(cubit.state.quantityInput, '262');
    cubit
      ..sideChanged(OrderSide.sell)
      ..fillMax();
    expect(cubit.state.quantityInput, '');
    expect(cubit.state.errorText, 'Enter a quantity');
    cubit.close();
  });

  test('submits at the LTP at submit time and ignores a double tap', () async {
    final cubit = open('RELIANCE')..quantityChanged('10');
    feed.push('RELIANCE', 295000);

    final first = cubit.submit();
    final second = cubit.submit(); // ignored: already submitting
    await Future.wait([first, second]);

    expect(cubit.state.status, OrderTicketStatus.success);
    expect(cubit.state.executedOrder!.price, Money.parse('2950.00'));
    expect(portfolio.portfolio.orders, hasLength(1));
    expect(portfolio.portfolio.balance, Money.parse('970500.00'));
    await cubit.close();
  });
}
