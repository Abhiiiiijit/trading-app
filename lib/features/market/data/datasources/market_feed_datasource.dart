import '../models/price_tick_model.dart';

/// A source of raw price ticks. The app ships a mock implementation; a real
/// WebSocket feed would implement the same interface.
abstract interface class MarketFeedDataSource {
  /// Broadcast stream of ticks.
  Stream<PriceTickModel> get ticks;

  /// Starts emitting ticks from the given opening prices (in paise).
  void start(Map<String, int> openingPricesPaise);

  double get ticksPerSecondPerStock;
  set ticksPerSecondPerStock(double value);

  bool get isPaused;
  void pause();
  void resume();

  Future<void> dispose();
}
