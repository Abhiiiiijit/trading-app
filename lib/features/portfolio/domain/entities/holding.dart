import 'package:equatable/equatable.dart';

import '../../../../core/money/money.dart';

/// Shares of one stock currently held.
///
/// The total amount paid ([investedAmount]) is stored rather than the average
/// price, so repeated buys never accumulate rounding error; the average is
/// derived (and rounded) only for display.
final class Holding extends Equatable {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.investedAmount,
  }) : assert(quantity > 0, 'a holding must have shares');

  final String symbol;
  final int quantity;
  final Money investedAmount;

  /// Average cost per share, rounded to the nearest paisa.
  Money get averagePrice => investedAmount.dividedBy(quantity);

  @override
  List<Object?> get props => [symbol, quantity, investedAmount];
}
