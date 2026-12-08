import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/data/datasources/market_feed_datasource.dart';
import 'package:trading_app/features/market/data/datasources/stock_universe_local_datasource.dart';
import 'package:trading_app/features/market/data/models/price_tick_model.dart';
import 'package:trading_app/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';

/// Feed driven manually by the test.
class ManualFeed implements MarketFeedDataSource {
  final _controller = StreamController<PriceTickModel>.broadcast(sync: true);
  Map<String, int>? started;
  int _seq = 0;

  void push(String symbol, int paise) => _controller.add(
    PriceTickModel(symbol: symbol, pricePaise: paise, sequence: ++_seq),
  );

  @override
  Stream<PriceTickModel> get ticks => _controller.stream;
  @override
  void start(Map<String, int> openingPricesPaise) =>
      started = openingPricesPaise;
  @override
  double ticksPerSecondPerStock = 2;
  @override
  bool isPaused = false;
  @override
  void pause() => isPaused = true;
  @override
  void resume() => isPaused = false;
  @override
  Future<void> dispose() => _controller.close();
}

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

  test('exposes the 10 stocks and starts the feed at previous close', () {
    expect(repository.stocks.map((s) => s.symbol), [
      'RELIANCE',
      'TCS',
      'INFY',
      'HDFCBANK',
      'ICICIBANK',
      'SBIN',
      'ITC',
      'LT',
      'BHARTIARTL',
      'AXISBANK',
    ]);
    expect(feed.started!['RELIANCE'], 294535);
    expect(
      repository.latestQuote('RELIANCE')!.lastPrice,
      Money.parse('2945.35'),
    );
  });

  test('ticks update the latest quote and are broadcast', () async {
    final received = <Quote>[];
    repository.watchQuotes().listen(received.add);

    feed.push('TCS', 381500);
    feed.push('TCS', 381000);

    final quote = repository.latestQuote('TCS')!;
    expect(quote.lastPrice, Money.parse('3810.00'));
    expect(quote.direction, TickDirection.down);
    expect(quote.change, Money.parse('-2.05'));
    expect(received.map((q) => q.direction), [
      TickDirection.up,
      TickDirection.down,
    ]);
  });

  test('ignores ticks for unknown symbols', () {
    feed.push('UNKNOWN', 100);
    expect(repository.latestQuote('UNKNOWN'), isNull);
  });

  test('controls rate and pause on the feed', () {
    repository.setTicksPerSecondPerStock(10);
    repository.setPaused(true);
    expect(repository.feedStatus.ticksPerSecondPerStock, 10);
    expect(repository.feedStatus.isPaused, isTrue);
  });
}
