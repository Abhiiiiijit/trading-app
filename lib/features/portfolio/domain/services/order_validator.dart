import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/money/money.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/result/result.dart';
import '../../../market/domain/entities/quote.dart';
import '../entities/order_side.dart';
import '../entities/portfolio.dart';

/// Outcome of checking an order form.
///
/// [quantity] and [value] are filled whenever the quantity itself parses, so
/// the UI can show the projected value even when funds are insufficient.
final class OrderCheck extends Equatable {
  const OrderCheck({this.quantity, this.value, this.failure});

  final int? quantity;

  /// quantity × LTP.
  final Money? value;
  final Failure? failure;

  bool get isValid => failure == null && quantity != null;

  @override
  List<Object?> get props => [quantity, value, failure];
}

/// Business rules for market orders.
abstract final class OrderValidator {
  static const maxQuantityPerOrder = 100000;

  static final _wholeNumber = RegExp(r'^\d+$');
  static final _decimal = RegExp(r'^[+-]?\d*[.,]\d*$');
  static final _negative = RegExp(r'^-\s*\d+$');

  /// Parses user input into a share quantity: a whole number from 1 to
  /// [maxQuantityPerOrder]. Rejects empty, fractional, negative, zero and
  /// non-numeric input with a user-facing message.
  static Result<int> parseQuantity(String raw) {
    final input = raw.trim();
    if (input.isEmpty) {
      return const Err(InvalidQuantityFailure('Enter a quantity'));
    }
    if (_decimal.hasMatch(input) && input.length > 1) {
      return const Err(
        InvalidQuantityFailure('Quantity must be a whole number'),
      );
    }
    if (_negative.hasMatch(input)) {
      return const Err(InvalidQuantityFailure('Quantity must be at least 1'));
    }
    if (!_wholeNumber.hasMatch(input)) {
      return const Err(InvalidQuantityFailure('Enter a valid number'));
    }
    final digits = input.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.length > maxQuantityPerOrder.toString().length) {
      return Err(_tooLarge);
    }
    final quantity = int.parse(digits);
    if (quantity < 1) {
      return const Err(InvalidQuantityFailure('Quantity must be at least 1'));
    }
    if (quantity > maxQuantityPerOrder) return Err(_tooLarge);
    return Success(quantity);
  }

  static final _tooLarge = InvalidQuantityFailure(
    'Maximum ${MoneyFormatter.quantity(maxQuantityPerOrder)} shares per order',
  );

  /// Validates an order against the live [quote] and the [portfolio]:
  /// Buy needs `quantity × LTP ≤ balance`; Sell needs `quantity ≤ held`.
  static OrderCheck check({
    required OrderSide side,
    required String rawQuantity,
    required Quote quote,
    required Portfolio portfolio,
  }) {
    switch (parseQuantity(rawQuantity)) {
      case Err(:final failure):
        return OrderCheck(failure: failure);
      case Success(value: final quantity):
        final value = quote.lastPrice.times(quantity);
        return OrderCheck(
          quantity: quantity,
          value: value,
          failure: _ruleFailure(
            side: side,
            quantity: quantity,
            value: value,
            symbol: quote.symbol,
            portfolio: portfolio,
          ),
        );
    }
  }

  static Failure? _ruleFailure({
    required OrderSide side,
    required int quantity,
    required Money value,
    required String symbol,
    required Portfolio portfolio,
  }) {
    switch (side) {
      case OrderSide.buy:
        if (value > portfolio.balance) {
          return InsufficientFundsFailure(
            required: value,
            available: portfolio.balance,
          );
        }
      case OrderSide.sell:
        final held = portfolio.quantityHeld(symbol);
        if (quantity > held) {
          return InsufficientHoldingFailure(
            symbol: symbol,
            requested: quantity,
            held: held,
          );
        }
    }
    return null;
  }

  /// Largest valid quantity right now: what the balance affords (Buy) or
  /// what is held (Sell), capped at [maxQuantityPerOrder].
  static int maxQuantity({
    required OrderSide side,
    required Quote quote,
    required Portfolio portfolio,
  }) {
    final max = switch (side) {
      OrderSide.buy => portfolio.balance.wholeUnitsOf(quote.lastPrice),
      OrderSide.sell => portfolio.quantityHeld(quote.symbol),
    };
    return max > maxQuantityPerOrder ? maxQuantityPerOrder : max;
  }
}
