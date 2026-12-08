import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/scheduling/flush_scheduler.dart';
import 'package:trading_app/features/market/data/datasources/stock_universe_local_datasource.dart';
import 'package:trading_app/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app/features/market/domain/usecases/market_usecases.dart';
import 'package:trading_app/features/market/presentation/bloc/market_bloc.dart';

import '../../../helpers/manual_feed.dart';

void main() {
  late ManualFeed feed;
  late MarketRepositoryImpl repository;

  setUp(() {
    feed = ManualFeed();
    repository = MarketRepositoryImpl(
      feed: feed,
      universe: const StockUniverseLocalDataSource(),
    )..start();
  });

  MarketBloc build() => MarketBloc(
    getStockUniverse: GetStockUniverse(repository),
    getLatestQuotes: GetLatestQuotes(repository),
    watchQuotes: WatchQuotes(repository),
    flushScheduler: const TimerFlushScheduler(),
  );

  test('initial state has all stocks at their opening quote', () {
    final bloc = build();
    expect(bloc.state.stocks, hasLength(10));
    expect(bloc.state.quotes['TCS']!.lastPrice, Money.parse('3812.05'));
    bloc.close();
  });

  blocTest<MarketBloc, MarketState>(
    'coalesces a burst of 200 ticks into a single state update '
    'holding the latest price of each symbol',
    build: build,
    act: (bloc) async {
      bloc.add(const MarketSubscriptionRequested());
      await Future<void>.delayed(Duration.zero);
      for (var i = 1; i <= 100; i++) {
        feed
          ..push('RELIANCE', 294535 + i * 5)
          ..push('INFY', 153270 - i * 5);
      }
    },
    wait: const Duration(milliseconds: 20),
    expect: () => [
      isA<MarketState>()
          .having(
            (s) => s.quotes['RELIANCE']!.lastPrice,
            'RELIANCE',
            Money.parse('2950.35'),
          )
          .having(
            (s) => s.quotes['INFY']!.lastPrice,
            'INFY',
            Money.parse('1527.70'),
          )
          .having(
            (s) => s.quotes['TCS']!.lastPrice,
            'TCS untouched',
            Money.parse('3812.05'),
          ),
    ],
  );

  blocTest<MarketBloc, MarketState>(
    'ticks in separate frames produce separate updates',
    build: build,
    act: (bloc) async {
      bloc.add(const MarketSubscriptionRequested());
      await Future<void>.delayed(Duration.zero);
      feed.push('SBIN', 81250);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      feed.push('SBIN', 81255);
    },
    wait: const Duration(milliseconds: 20),
    expect: () => [
      isA<MarketState>().having(
        (s) => s.quotes['SBIN']!.lastPrice.paise,
        'SBIN',
        81250,
      ),
      isA<MarketState>().having(
        (s) => s.quotes['SBIN']!.lastPrice.paise,
        'SBIN',
        81255,
      ),
    ],
  );

  blocTest<MarketBloc, MarketState>(
    'subscribing twice does not double-count ticks',
    build: build,
    act: (bloc) async {
      bloc
        ..add(const MarketSubscriptionRequested())
        ..add(const MarketSubscriptionRequested());
      await Future<void>.delayed(Duration.zero);
      feed.push('ITC', 43290);
    },
    wait: const Duration(milliseconds: 20),
    expect: () => [isA<MarketState>()],
  );
}
