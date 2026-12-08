import 'package:equatable/equatable.dart';

import '../../../../core/money/money.dart';
import '../../../../core/money/percent.dart';
import 'stock.dart';

/// Direction of the latest tick relative to the previous tick.
enum TickDirection { up, down, unchanged }

/// The live price of a stock at a point in time.
final class Quote extends Equatable {
  const Quote({
    required this.symbol,
    required this.lastPrice,
    required this.previousClose,
    required this.direction,
    required this.sequence,
  });

  /// The quote before any tick has arrived: LTP equals previous close.
  factory Quote.opening(Stock stock) => Quote(
    symbol: stock.symbol,
    lastPrice: stock.previousClose,
    previousClose: stock.previousClose,
    direction: TickDirection.unchanged,
    sequence: 0,
  );

  final String symbol;

  /// Last traded price (LTP).
  final Money lastPrice;
  final Money previousClose;

  /// Movement of the latest tick, used for the up/down flash.
  final TickDirection direction;

  /// Monotonic per-feed tick number. Distinguishes two ticks at equal price.
  final int sequence;

  Money get change => lastPrice - previousClose;
  Percent get changePercent => Percent.ratio(change, previousClose);

  /// The quote after a new tick at [price].
  Quote next({required Money price, required int sequence}) => Quote(
    symbol: symbol,
    lastPrice: price,
    previousClose: previousClose,
    direction: price > lastPrice
        ? TickDirection.up
        : (price < lastPrice ? TickDirection.down : TickDirection.unchanged),
    sequence: sequence,
  );

  @override
  List<Object?> get props => [
    symbol,
    lastPrice,
    previousClose,
    direction,
    sequence,
  ];
}
