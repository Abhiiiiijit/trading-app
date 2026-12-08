import '../entities/feed_status.dart';
import '../entities/quote.dart';
import '../entities/stock.dart';

/// The single source of price data for the whole app.
abstract interface class MarketRepository {
  /// The tradable stocks, in display order.
  List<Stock> get stocks;

  /// Every tick, as an updated [Quote]. Broadcast; never completes.
  Stream<Quote> watchQuotes();

  /// The most recent quote for [symbol], or `null` for an unknown symbol.
  Quote? latestQuote(String symbol);

  /// The most recent quote of every stock, keyed by symbol.
  Map<String, Quote> latestQuotes();

  FeedStatus get feedStatus;

  void setTicksPerSecondPerStock(double rate);

  void setPaused(bool paused);
}
