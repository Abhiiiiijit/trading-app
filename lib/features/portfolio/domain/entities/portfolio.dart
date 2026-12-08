import 'package:equatable/equatable.dart';

import '../../../../core/money/money.dart';
import 'holding.dart';
import 'order.dart';
import 'order_side.dart';

/// Wallet balance, holdings and order history, kept together so an order
/// updates all three as one unit.
final class Portfolio extends Equatable {
  Portfolio({
    required this.balance,
    Map<String, Holding> holdings = const {},
    List<Order> orders = const [],
  }) : holdings = Map.unmodifiable(holdings),
       orders = List.unmodifiable(orders);

  factory Portfolio.initial() => Portfolio(balance: initialBalance);

  /// Starting virtual cash: ₹10,00,000.
  static final initialBalance = Money.fromRupees(1000000);

  final Money balance;
  final Map<String, Holding> holdings;

  /// Newest first.
  final List<Order> orders;

  int quantityHeld(String symbol) => holdings[symbol]?.quantity ?? 0;

  /// Applies an order that has already been validated.
  ///
  /// * Buy: balance −= value; the holding's quantity and invested amount grow,
  ///   so the average price becomes the exact weighted average.
  /// * Sell: balance += value; the cost of the shares sold is removed
  ///   proportionally (average price unchanged) and the difference is the
  ///   realized P&L. A holding that reaches zero shares is removed.
  ///
  /// Throws [StateError] if the order would overdraw the wallet or sell
  /// shares that are not held; validation must prevent that.
  (Portfolio, Order) execute({
    required String orderId,
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money price,
    required DateTime placedAt,
  }) {
    if (quantity <= 0) throw StateError('Quantity must be positive');
    if (!price.isPositive) throw StateError('Price must be positive');
    final value = price.times(quantity);
    final next = Map.of(holdings);
    final Money newBalance;
    Money? realizedPnl;

    switch (side) {
      case OrderSide.buy:
        if (value > balance) throw StateError('Insufficient funds');
        newBalance = balance - value;
        final current = holdings[symbol];
        next[symbol] = Holding(
          symbol: symbol,
          quantity: (current?.quantity ?? 0) + quantity,
          investedAmount: (current?.investedAmount ?? Money.zero) + value,
        );
      case OrderSide.sell:
        final current = holdings[symbol];
        if (current == null || quantity > current.quantity) {
          throw StateError('Insufficient holding');
        }
        newBalance = balance + value;
        final remaining = current.quantity - quantity;
        final costOfSold = remaining == 0
            ? current.investedAmount
            : current.investedAmount.scaled(quantity, current.quantity);
        realizedPnl = value - costOfSold;
        if (remaining == 0) {
          next.remove(symbol);
        } else {
          next[symbol] = Holding(
            symbol: symbol,
            quantity: remaining,
            investedAmount: current.investedAmount - costOfSold,
          );
        }
    }

    final order = Order(
      id: orderId,
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: price,
      placedAt: placedAt,
      balanceAfter: newBalance,
      realizedPnl: realizedPnl,
    );
    return (
      Portfolio(
        balance: newBalance,
        holdings: next,
        orders: [order, ...orders],
      ),
      order,
    );
  }

  @override
  List<Object?> get props => [balance, holdings, orders];
}
