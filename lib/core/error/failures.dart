import 'package:equatable/equatable.dart';

import '../money/money.dart';
import '../money/money_formatter.dart';

/// A domain-level error. Use cases return these instead of throwing.
///
/// [message] is user-facing and is shown as-is in the UI.
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Generic invalid input (e.g. an out-of-range setting).
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Quantity is empty, fractional, negative, zero or too large.
final class InvalidQuantityFailure extends Failure {
  const InvalidQuantityFailure(super.message);
}

/// A buy order costs more than the available balance.
final class InsufficientFundsFailure extends Failure {
  InsufficientFundsFailure({required this.required, required this.available})
      : super(
          'Insufficient funds: need '
          '${MoneyFormatter.format(required - available)} more',
        );

  final Money required;
  final Money available;

  Money get shortfall => required - available;

  @override
  List<Object?> get props => [required, available];
}

/// A sell order is for more shares than are held.
final class InsufficientHoldingFailure extends Failure {
  InsufficientHoldingFailure({
    required this.symbol,
    required this.requested,
    required this.held,
  }) : super(
          held == 0
              ? "You don't hold any $symbol"
              : 'You can sell at most ${MoneyFormatter.quantity(held)} '
                  '$symbol',
        );

  final String symbol;
  final int requested;
  final int held;

  @override
  List<Object?> get props => [symbol, requested, held];
}

/// No live price is available for the symbol.
final class PriceUnavailableFailure extends Failure {
  const PriceUnavailableFailure(this.symbol)
      : super('No live price available for $symbol');

  final String symbol;
}

/// The symbol is not one of the tradable stocks.
final class UnknownStockFailure extends Failure {
  const UnknownStockFailure(this.symbol) : super('Unknown stock: $symbol');

  final String symbol;
}

/// Watchlist name is empty, too long or already used.
final class WatchlistNameFailure extends Failure {
  const WatchlistNameFailure(super.message);
}

final class WatchlistNotFoundFailure extends Failure {
  const WatchlistNotFoundFailure() : super('That watchlist no longer exists');
}

final class WatchlistLimitFailure extends Failure {
  const WatchlistLimitFailure(super.message);
}

final class DuplicateStockFailure extends Failure {
  const DuplicateStockFailure({required this.symbol, required this.watchlistName})
      : super('$symbol is already in $watchlistName');

  final String symbol;
  final String watchlistName;
}

/// Reading or writing local storage failed.
final class StorageFailure extends Failure {
  const StorageFailure(super.message);
}
