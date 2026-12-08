import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/scheduling/flush_scheduler.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/core/utils/clock.dart';
import 'package:trading_app/features/holdings/data/datasources/holdings_preferences_local_datasource.dart';
import 'package:trading_app/features/holdings/data/repositories/holdings_preferences_repository_impl.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';
import 'package:trading_app/features/holdings/domain/usecases/holdings_usecases.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_bloc.dart';
import 'package:trading_app/features/market/data/datasources/stock_universe_local_datasource.dart';
import 'package:trading_app/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app/features/market/domain/usecases/market_usecases.dart';
import 'package:trading_app/features/portfolio/data/datasources/portfolio_local_datasource.dart';
import 'package:trading_app/features/portfolio/data/repositories/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/domain/entities/order_side.dart';
import 'package:trading_app/features/portfolio/domain/usecases/portfolio_usecases.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/manual_feed.dart';

void main() {
  late ManualFeed feed;
  late MarketRepositoryImpl market;
  late PortfolioRepositoryImpl portfolio;
  late KeyValueStore prefsStore;
  late PlaceMarketOrder place;

  setUp(() {
    feed = ManualFeed();
    market = MarketRepositoryImpl(
      feed: feed,
      universe: const StockUniverseLocalDataSource(),
    )..start();
    portfolio = PortfolioRepositoryImpl(
      local: PortfolioLocalDataSource(InMemoryKeyValueStore()),
    );
    prefsStore = InMemoryKeyValueStore();
    place = PlaceMarketOrder(
      market: market,
      portfolio: portfolio,
      clock: const SystemClock(),
      ids: SequentialIdGenerator(),
    );
  });

  /// Buys [qty] of [symbol] at exactly [paise] per share.
  Future<void> buy(String symbol, int qty, int paise) async {
    feed.push(symbol, paise);
    await place(
      PlaceOrderParams(symbol: symbol, side: OrderSide.buy, quantity: qty),
    );
  }

  HoldingsBloc build() {
    final prefs = HoldingsPreferencesRepositoryImpl(
      local: HoldingsPreferencesLocalDataSource(prefsStore),
    );
    return HoldingsBloc(
      getPortfolio: GetPortfolio(portfolio),
      watchPortfolio: WatchPortfolio(portfolio),
      getLatestQuotes: GetLatestQuotes(market),
      watchQuotes: WatchQuotes(market),
      getSort: GetHoldingsSort(prefs),
      buildView: const BuildHoldingsView(),
      saveSort: SaveHoldingsSort(prefs),
      flushScheduler: const TimerFlushScheduler(),
    );
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 5));

  test('is empty when nothing is held', () async {
    final bloc = build();
    expect(bloc.state.isEmpty, isTrue);
    expect(bloc.state.view.summary.currentValue, Money.zero);
    await bloc.close();
  });

  test('values existing holdings at the latest price on start', () async {
    await buy('INFY', 10, 150000);
    feed.push('INFY', 151050);
    final bloc = build();
    final row = bloc.state.rowOf('INFY')!;
    expect(row.currentValue, Money.parse('15105.00'));
    expect(row.pnl, Money.parse('105.00'));
    expect(bloc.state.view.summary.pnl, Money.parse('105.00'));
    await bloc.close();
  });

  test('a tick for a held stock updates its row and the totals', () async {
    await buy('INFY', 10, 150000);
    final bloc = build();
    feed.push('INFY', 149500);
    await settle();
    expect(bloc.state.rowOf('INFY')!.pnl, Money.parse('-50.00'));
    expect(bloc.state.view.summary.currentValue, Money.parse('14950.00'));
    await bloc.close();
  });

  test('ticks for stocks that are not held cause no work', () async {
    await buy('INFY', 10, 150000);
    final bloc = build();
    final states = <HoldingsState>[];
    final sub = bloc.stream.listen(states.add);
    for (var i = 0; i < 50; i++) {
      feed.push('TCS', 381000 + i * 5);
    }
    await settle();
    expect(states, isEmpty);
    await sub.cancel();
    await bloc.close();
  });

  test('a burst of ticks is valued once, at the latest prices', () async {
    await buy('INFY', 10, 150000);
    await buy('ITC', 100, 43000);
    final bloc = build();
    final states = <HoldingsState>[];
    final sub = bloc.stream.listen(states.add);
    for (var i = 1; i <= 100; i++) {
      feed
        ..push('INFY', 150000 + i * 5)
        ..push('ITC', 43000 - i * 5);
    }
    await settle();
    expect(states, hasLength(1));
    expect(states.single.rowOf('INFY')!.pnl, Money.parse('50.00'));
    expect(states.single.rowOf('ITC')!.pnl, Money.parse('-500.00'));
    expect(states.single.view.summary.pnl, Money.parse('-450.00'));
    await sub.cancel();
    await bloc.close();
  });

  test('price sorts keep rows still on ticks, flag staleness, and re-sort '
      'on request', () async {
    await buy('INFY', 10, 150000);
    await buy('ITC', 100, 43000);
    final bloc = build()
      ..add(HoldingsSortChanged(HoldingsSort.by(HoldingsSortField.pnl)));
    feed
      ..push('INFY', 151000) // +100
      ..push('ITC', 43000); // 0
    await settle();
    expect(bloc.state.order, ['INFY', 'ITC']);
    expect(bloc.state.isOrderStale, isFalse);

    feed.push('ITC', 43500); // +500: ITC should now be first
    await settle();
    expect(bloc.state.order, ['INFY', 'ITC'], reason: 'rows stay put');
    expect(bloc.state.isOrderStale, isTrue);

    bloc.add(const HoldingsResortRequested());
    await settle();
    expect(bloc.state.order, ['ITC', 'INFY']);
    expect(bloc.state.isOrderStale, isFalse);
    await bloc.close();
  });

  test('buying a new stock adds it in sorted position at once', () async {
    await buy('TCS', 1, 381000);
    final bloc = build();
    await buy('AXISBANK', 1, 116000);
    await settle();
    expect(bloc.state.order, ['AXISBANK', 'TCS']);
    await bloc.close();
  });

  test('selling everything removes the row', () async {
    await buy('INFY', 10, 150000);
    final bloc = build();
    await place(
      const PlaceOrderParams(
        symbol: 'INFY',
        side: OrderSide.sell,
        quantity: 10,
      ),
    );
    await settle();
    expect(bloc.state.isEmpty, isTrue);
    expect(bloc.state.order, isEmpty);
    await bloc.close();
  });

  test('the chosen sort is remembered by the next screen', () async {
    final first = build();
    final sort = HoldingsSort.by(HoldingsSortField.currentValue).reversed();
    first.add(HoldingsSortChanged(sort));
    await settle();
    await first.close();

    final second = build();
    expect(second.state.sort, sort);
    await second.close();
  });
}
