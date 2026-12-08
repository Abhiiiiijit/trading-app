import '../../../../core/error/exceptions.dart';
import '../../../../core/money/money.dart';
import '../../domain/entities/holding.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_side.dart';
import '../../domain/entities/portfolio.dart';

/// JSON mapping for [Portfolio]. Amounts are stored as integer paise.
abstract final class PortfolioModel {
  static const schemaVersion = 1;

  /// Order history kept on disk (newest first).
  static const maxStoredOrders = 500;

  static Map<String, Object?> toJson(Portfolio portfolio) => {
    'version': schemaVersion,
    'balancePaise': portfolio.balance.paise,
    'holdings': [
      for (final h in portfolio.holdings.values)
        {
          'symbol': h.symbol,
          'quantity': h.quantity,
          'investedPaise': h.investedAmount.paise,
        },
    ],
    'orders': [
      for (final o in portfolio.orders.take(maxStoredOrders))
        {
          'id': o.id,
          'symbol': o.symbol,
          'side': o.side.name,
          'quantity': o.quantity,
          'pricePaise': o.price.paise,
          'placedAt': o.placedAt.toUtc().toIso8601String(),
          'balanceAfterPaise': o.balanceAfter.paise,
          'realizedPnlPaise': o.realizedPnl?.paise,
        },
    ],
  };

  /// Throws [CorruptDataException] on any missing, mistyped or invalid value.
  static Portfolio fromJson(Object? json) {
    if (json
        case {
          'version': schemaVersion,
          'balancePaise': final int balance,
          'holdings': final List<Object?> holdings,
          'orders': final List<Object?> orders,
        }
        when balance >= 0) {
      return Portfolio(
        balance: Money.fromPaise(balance),
        holdings: {for (final h in holdings.map(_holding)) h.symbol: h},
        orders: orders.map(_order).toList(),
      );
    }
    throw CorruptDataException('Invalid portfolio', json);
  }

  static Holding _holding(Object? json) {
    if (json
        case {
          'symbol': final String symbol,
          'quantity': final int quantity,
          'investedPaise': final int invested,
        }
        when quantity > 0 && invested >= 0) {
      return Holding(
        symbol: symbol,
        quantity: quantity,
        investedAmount: Money.fromPaise(invested),
      );
    }
    throw CorruptDataException('Invalid holding', json);
  }

  static Order _order(Object? json) {
    if (json case {
      'id': final String id,
      'symbol': final String symbol,
      'side': final String side,
      'quantity': final int quantity,
      'pricePaise': final int price,
      'placedAt': final String placedAt,
      'balanceAfterPaise': final int balanceAfter,
    }) {
      final orderSide = OrderSide.values.asNameMap()[side];
      final time = DateTime.tryParse(placedAt);
      final realized = json['realizedPnlPaise'];
      if (orderSide != null &&
          time != null &&
          quantity > 0 &&
          price > 0 &&
          (realized == null || realized is int)) {
        return Order(
          id: id,
          symbol: symbol,
          side: orderSide,
          quantity: quantity,
          price: Money.fromPaise(price),
          placedAt: time.toLocal(),
          balanceAfter: Money.fromPaise(balanceAfter),
          realizedPnl: realized == null
              ? null
              : Money.fromPaise(realized as int),
        );
      }
    }
    throw CorruptDataException('Invalid order', json);
  }
}
