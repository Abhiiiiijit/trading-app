import 'package:equatable/equatable.dart';

import '../../../../core/money/money.dart';
import 'order_side.dart';

/// An executed market order.
final class Order extends Equatable {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.placedAt,
    required this.balanceAfter,
    this.realizedPnl,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  /// Execution price: the LTP at the moment the order was submitted.
  final Money price;
  final DateTime placedAt;

  /// Wallet balance right after this order.
  final Money balanceAfter;

  /// Profit or loss locked in by a sell (proceeds − cost of shares sold).
  final Money? realizedPnl;

  /// quantity × price, exact.
  Money get value => price.times(quantity);

  @override
  List<Object?> get props => [
    id,
    symbol,
    side,
    quantity,
    price,
    placedAt,
    balanceAfter,
    realizedPnl,
  ];
}
