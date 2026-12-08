import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../market/domain/entities/quote.dart';
import '../../../market/domain/repositories/market_repository.dart';
import '../entities/order.dart';
import '../entities/order_side.dart';
import '../entities/portfolio.dart';
import '../repositories/portfolio_repository.dart';
import '../services/order_validator.dart';

final class GetPortfolio implements SyncUseCase<Portfolio, NoParams> {
  const GetPortfolio(this._repository);
  final PortfolioRepository _repository;

  @override
  Result<Portfolio> call(NoParams params) => Success(_repository.portfolio);
}

final class WatchPortfolio implements StreamUseCase<Portfolio, NoParams> {
  const WatchPortfolio(this._repository);
  final PortfolioRepository _repository;

  @override
  Stream<Portfolio> call(NoParams params) => _repository.watch();
}

final class WatchPortfolioFailures implements StreamUseCase<Failure, NoParams> {
  const WatchPortfolioFailures(this._repository);
  final PortfolioRepository _repository;

  @override
  Stream<Failure> call(NoParams params) => _repository.failures;
}

final class CheckOrderParams extends Equatable {
  const CheckOrderParams({
    required this.side,
    required this.rawQuantity,
    required this.quote,
    required this.portfolio,
  });

  final OrderSide side;
  final String rawQuantity;
  final Quote quote;
  final Portfolio portfolio;

  @override
  List<Object?> get props => [side, rawQuantity, quote, portfolio];
}

/// Live form validation for the order ticket.
final class CheckOrder implements SyncUseCase<OrderCheck, CheckOrderParams> {
  const CheckOrder();

  @override
  Result<OrderCheck> call(CheckOrderParams params) => Success(
    OrderValidator.check(
      side: params.side,
      rawQuantity: params.rawQuantity,
      quote: params.quote,
      portfolio: params.portfolio,
    ),
  );
}

final class MaxOrderQuantityParams extends Equatable {
  const MaxOrderQuantityParams({
    required this.side,
    required this.quote,
    required this.portfolio,
  });

  final OrderSide side;
  final Quote quote;
  final Portfolio portfolio;

  @override
  List<Object?> get props => [side, quote, portfolio];
}

final class GetMaxOrderQuantity
    implements SyncUseCase<int, MaxOrderQuantityParams> {
  const GetMaxOrderQuantity();

  @override
  Result<int> call(MaxOrderQuantityParams params) => Success(
    OrderValidator.maxQuantity(
      side: params.side,
      quote: params.quote,
      portfolio: params.portfolio,
    ),
  );
}

final class PlaceOrderParams extends Equatable {
  const PlaceOrderParams({
    required this.symbol,
    required this.side,
    required this.quantity,
  });

  final String symbol;
  final OrderSide side;
  final int quantity;

  @override
  List<Object?> get props => [symbol, side, quantity];
}

/// Executes a market order at the LTP **at the moment of submission**.
///
/// Reading the price, re-validating and applying the order all happen
/// synchronously before the first `await`, so no tick or other order can
/// interleave: the order is atomic with respect to the rest of the app.
final class PlaceMarketOrder implements UseCase<Order, PlaceOrderParams> {
  const PlaceMarketOrder({
    required this._market,
    required this._portfolio,
    required this._clock,
    required this._ids,
  });

  final MarketRepository _market;
  final PortfolioRepository _portfolio;
  final Clock _clock;
  final IdGenerator _ids;

  @override
  Future<Result<Order>> call(PlaceOrderParams params) async {
    final quote = _market.latestQuote(params.symbol);
    if (quote == null) return Err(PriceUnavailableFailure(params.symbol));

    final current = _portfolio.portfolio;
    final check = OrderValidator.check(
      side: params.side,
      rawQuantity: '${params.quantity}',
      quote: quote,
      portfolio: current,
    );
    if (check.failure case final failure?) return Err(failure);

    final (next, order) = current.execute(
      orderId: _ids.next('ORD'),
      symbol: params.symbol,
      side: params.side,
      quantity: params.quantity,
      price: quote.lastPrice,
      placedAt: _clock.now(),
    );

    return switch (await _portfolio.commit(next)) {
      Success() => Success(order),
      Err(:final failure) => Err(failure),
    };
  }
}

/// Restores the starting balance and clears holdings and orders.
final class ResetPortfolio implements UseCase<Portfolio, NoParams> {
  const ResetPortfolio(this._repository);
  final PortfolioRepository _repository;

  @override
  Future<Result<Portfolio>> call(NoParams params) async {
    final initial = Portfolio.initial();
    return switch (await _repository.commit(initial)) {
      Success() => Success(initial),
      Err(:final failure) => Err(failure),
    };
  }
}
