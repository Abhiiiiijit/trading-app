import 'dart:async';
import 'dart:math';

import '../../domain/market_config.dart';
import '../models/price_tick_model.dart';
import 'market_feed_datasource.dart';

/// Simulated exchange feed.
///
/// * **Rate:** on average [ticksPerSecondPerStock] ticks per stock per second.
///   A single periodic timer runs every [interval]; each run emits as many
///   ticks as the elapsed time calls for (fractional ticks carry over), and
///   each tick goes to a random stock, so arrivals are bursty like a real
///   market rather than perfectly regular.
/// * **Price model:** a mean-reverting random walk. Each tick moves the price
///   by a normally distributed fraction of itself, pulled back towards the
///   opening price, then snapped to the ₹0.05 exchange tick size. Prices are
///   whole paise; the simulation uses doubles only to *generate* a move.
/// * Prices are clamped to ±[maxDeviation] of the opening price.
final class MockMarketFeedDataSource implements MarketFeedDataSource {
  MockMarketFeedDataSource({
    double ticksPerSecondPerStock = MarketConfig.defaultTicksPerSecondPerStock,
    Random? random,
    this.interval = const Duration(milliseconds: 20),
    this.volatilityPerTick = 0.0007,
    this.meanReversionPerTick = 0.002,
    this.maxDeviation = 0.2,
  }) : _rate = ticksPerSecondPerStock,
       _random = random ?? Random();

  /// Exchange tick size: ₹0.05.
  static const int tickSizePaise = 5;

  final Duration interval;
  final double volatilityPerTick;
  final double meanReversionPerTick;
  final double maxDeviation;

  final Random _random;
  final _controller = StreamController<PriceTickModel>.broadcast(sync: true);
  final Map<String, int> _prices = {};
  final Map<String, int> _anchors = {};
  List<String> _symbols = const [];

  double _rate;
  Timer? _timer;
  int _lastTimerTick = 0;
  double _carry = 0;
  int _sequence = 0;
  bool _started = false;

  @override
  Stream<PriceTickModel> get ticks => _controller.stream;

  @override
  double get ticksPerSecondPerStock => _rate;

  @override
  set ticksPerSecondPerStock(double value) {
    if (value <= 0 || value.isNaN) {
      throw ArgumentError.value(value, 'ticksPerSecondPerStock');
    }
    _rate = value;
  }

  @override
  bool get isPaused => _timer == null;

  /// Current simulated price of [symbol] in paise (for tests and debugging).
  int? priceOf(String symbol) => _prices[symbol];

  @override
  void start(Map<String, int> openingPricesPaise) {
    if (_started) return;
    _started = true;
    _prices.addAll(openingPricesPaise);
    _anchors.addAll(openingPricesPaise);
    _symbols = List.unmodifiable(openingPricesPaise.keys);
    resume();
  }

  @override
  void pause() {
    _timer?.cancel();
    _timer = null;
    _carry = 0;
  }

  @override
  void resume() {
    if (!_started || _timer != null || _symbols.isEmpty) return;
    _lastTimerTick = 0;
    _timer = Timer.periodic(interval, _onTimer);
  }

  void _onTimer(Timer timer) {
    // timer.tick counts elapsed intervals even if callbacks were delayed,
    // so a busy event loop does not lower the effective tick rate.
    final elapsedIntervals = timer.tick - _lastTimerTick;
    _lastTimerTick = timer.tick;
    final seconds =
        elapsedIntervals *
        interval.inMicroseconds /
        Duration.microsecondsPerSecond;
    final perSecond = _rate * _symbols.length;
    final expected = seconds * perSecond + _carry;
    var count = expected.floor();
    _carry = expected - count;

    // After a long stall (e.g. app backgrounded) don't flood: cap at 1s worth.
    final cap = max(1, perSecond.ceil());
    if (count > cap) {
      count = cap;
      _carry = 0;
    }
    for (var i = 0; i < count; i++) {
      _emit(_symbols[_random.nextInt(_symbols.length)]);
    }
  }

  void _emit(String symbol) {
    final price = _prices[symbol]!;
    final anchor = _anchors[symbol]!;
    final shock = _gaussian() * volatilityPerTick;
    final pull = meanReversionPerTick * (anchor - price) / anchor;
    final rawMovePaise = price * (shock + pull);
    var movePaise = (rawMovePaise / tickSizePaise).round() * tickSizePaise;
    if (movePaise == 0) {
      // Every tick is a trade at a new price so the UI visibly moves.
      movePaise = _random.nextBool() ? tickSizePaise : -tickSizePaise;
    }
    final lower = _snap((anchor * (1 - maxDeviation)).round());
    final upper = _snap((anchor * (1 + maxDeviation)).round());
    final next = min(max(price + movePaise, max(tickSizePaise, lower)), upper);
    _prices[symbol] = next;
    _controller.add(
      PriceTickModel(symbol: symbol, pricePaise: next, sequence: ++_sequence),
    );
  }

  int _snap(int paise) => (paise ~/ tickSizePaise) * tickSizePaise;

  /// Standard normal sample (Box–Muller).
  double _gaussian() {
    final u1 = 1 - _random.nextDouble(); // (0, 1]
    final u2 = _random.nextDouble();
    return sqrt(-2 * log(u1)) * cos(2 * pi * u2);
  }

  @override
  Future<void> dispose() async {
    pause();
    await _controller.close();
  }
}
