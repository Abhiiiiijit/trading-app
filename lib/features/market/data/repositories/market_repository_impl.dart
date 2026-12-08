import 'dart:async';

import '../../../../core/money/money.dart';
import '../../domain/entities/feed_status.dart';
import '../../domain/entities/quote.dart';
import '../../domain/entities/stock.dart';
import '../../domain/repositories/market_repository.dart';
import '../datasources/market_feed_datasource.dart';
import '../datasources/stock_universe_local_datasource.dart';
import '../models/price_tick_model.dart';

/// Turns raw feed ticks into [Quote]s and keeps the latest quote per symbol.
///
/// This cache is what "LTP at the moment of submission" reads, so every part
/// of the app agrees on the current price.
final class MarketRepositoryImpl implements MarketRepository {
  MarketRepositoryImpl({
    required this._feed,
    required StockUniverseLocalDataSource universe,
  }) : _stocks = List.unmodifiable(
         universe.stocks().map((model) => model.toEntity()),
       ) {
    for (final stock in _stocks) {
      _latest[stock.symbol] = Quote.opening(stock);
    }
  }

  final MarketFeedDataSource _feed;
  final List<Stock> _stocks;
  final Map<String, Quote> _latest = {};
  final _quotes = StreamController<Quote>.broadcast(sync: true);
  StreamSubscription<PriceTickModel>? _subscription;

  /// Connects to the feed and starts receiving ticks. Idempotent.
  void start() {
    if (_subscription != null) return;
    _subscription = _feed.ticks.listen(_onTick);
    _feed.start({
      for (final stock in _stocks) stock.symbol: stock.previousClose.paise,
    });
  }

  void _onTick(PriceTickModel tick) {
    final previous = _latest[tick.symbol];
    if (previous == null) return; // ignore symbols we don't trade
    final quote = previous.next(
      price: Money.fromPaise(tick.pricePaise),
      sequence: tick.sequence,
    );
    _latest[tick.symbol] = quote;
    _quotes.add(quote);
  }

  @override
  List<Stock> get stocks => _stocks;

  @override
  Stream<Quote> watchQuotes() => _quotes.stream;

  @override
  Quote? latestQuote(String symbol) => _latest[symbol];

  @override
  Map<String, Quote> latestQuotes() => Map.unmodifiable(_latest);

  @override
  FeedStatus get feedStatus => FeedStatus(
    ticksPerSecondPerStock: _feed.ticksPerSecondPerStock,
    isPaused: _feed.isPaused,
  );

  @override
  void setTicksPerSecondPerStock(double rate) =>
      _feed.ticksPerSecondPerStock = rate;

  @override
  void setPaused(bool paused) => paused ? _feed.pause() : _feed.resume();

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _feed.dispose();
    await _quotes.close();
  }
}
