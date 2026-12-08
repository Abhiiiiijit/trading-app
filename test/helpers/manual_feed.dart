import 'dart:async';

import 'package:trading_app/features/market/data/datasources/market_feed_datasource.dart';
import 'package:trading_app/features/market/data/models/price_tick_model.dart';

/// A [MarketFeedDataSource] driven by the test: ticks are pushed manually.
class ManualFeed implements MarketFeedDataSource {
  final _controller = StreamController<PriceTickModel>.broadcast(sync: true);
  Map<String, int>? started;
  int _sequence = 0;

  void push(String symbol, int pricePaise) => _controller.add(
    PriceTickModel(
      symbol: symbol,
      pricePaise: pricePaise,
      sequence: ++_sequence,
    ),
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
