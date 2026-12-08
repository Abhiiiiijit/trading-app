/// Tunables for the market-data feed.
abstract final class MarketConfig {
  /// Default tick rate. Change this constant (or use Debug settings at
  /// runtime) to make the feed faster or slower.
  static const double defaultTicksPerSecondPerStock = 2;

  static const double minTicksPerSecondPerStock = 0.5;
  static const double maxTicksPerSecondPerStock = 20;

  /// Rates offered in Debug settings. 5+/stock is the stress level.
  static const List<double> tickRatePresets = [0.5, 1, 2, 5, 10, 20];
}
