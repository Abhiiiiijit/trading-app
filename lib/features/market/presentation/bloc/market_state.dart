part of 'market_bloc.dart';

final class MarketState extends Equatable {
  const MarketState({
    required this.stocks,
    required this.quotes,
    this.measuredTicksPerSecond = 0,
  });

  /// Tradable stocks in display order.
  final List<Stock> stocks;

  /// Latest quote per symbol.
  final Map<String, Quote> quotes;

  /// Ticks actually received over the last second (shown in the app bar).
  final int measuredTicksPerSecond;

  Quote? quoteOf(String symbol) => quotes[symbol];

  Stock? stockOf(String symbol) {
    for (final stock in stocks) {
      if (stock.symbol == symbol) return stock;
    }
    return null;
  }

  MarketState copyWith({
    Map<String, Quote>? quotes,
    int? measuredTicksPerSecond,
  }) {
    return MarketState(
      stocks: stocks,
      quotes: quotes ?? this.quotes,
      measuredTicksPerSecond:
          measuredTicksPerSecond ?? this.measuredTicksPerSecond,
    );
  }

  @override
  List<Object?> get props => [stocks, quotes, measuredTicksPerSecond];
}
