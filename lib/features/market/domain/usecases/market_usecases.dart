import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/feed_status.dart';
import '../entities/quote.dart';
import '../entities/stock.dart';
import '../market_config.dart';
import '../repositories/market_repository.dart';

/// The 10 tradable stocks.
final class GetStockUniverse implements SyncUseCase<List<Stock>, NoParams> {
  const GetStockUniverse(this._repository);
  final MarketRepository _repository;

  @override
  Result<List<Stock>> call(NoParams params) => Success(_repository.stocks);
}

/// One stock by symbol.
final class GetStock implements SyncUseCase<Stock, String> {
  const GetStock(this._repository);
  final MarketRepository _repository;

  @override
  Result<Stock> call(String symbol) {
    for (final stock in _repository.stocks) {
      if (stock.symbol == symbol) return Success(stock);
    }
    return Err(UnknownStockFailure(symbol));
  }
}

/// All ticks for all stocks.
final class WatchQuotes implements StreamUseCase<Quote, NoParams> {
  const WatchQuotes(this._repository);
  final MarketRepository _repository;

  @override
  Stream<Quote> call(NoParams params) => _repository.watchQuotes();
}

/// Ticks for one stock only.
final class WatchSymbolQuote implements StreamUseCase<Quote, String> {
  const WatchSymbolQuote(this._repository);
  final MarketRepository _repository;

  @override
  Stream<Quote> call(String symbol) =>
      _repository.watchQuotes().where((quote) => quote.symbol == symbol);
}

/// The current quote for one stock, at the moment of the call.
final class GetLatestQuote implements SyncUseCase<Quote, String> {
  const GetLatestQuote(this._repository);
  final MarketRepository _repository;

  @override
  Result<Quote> call(String symbol) {
    final quote = _repository.latestQuote(symbol);
    return quote == null
        ? Err(PriceUnavailableFailure(symbol))
        : Success(quote);
  }
}

/// The current quote of every stock.
final class GetLatestQuotes
    implements SyncUseCase<Map<String, Quote>, NoParams> {
  const GetLatestQuotes(this._repository);
  final MarketRepository _repository;

  @override
  Result<Map<String, Quote>> call(NoParams params) =>
      Success(_repository.latestQuotes());
}

final class GetFeedStatus implements SyncUseCase<FeedStatus, NoParams> {
  const GetFeedStatus(this._repository);
  final MarketRepository _repository;

  @override
  Result<FeedStatus> call(NoParams params) => Success(_repository.feedStatus);
}

/// Changes how many ticks per second each stock receives.
final class SetTickRate implements SyncUseCase<FeedStatus, double> {
  const SetTickRate(this._repository);
  final MarketRepository _repository;

  @override
  Result<FeedStatus> call(double ticksPerSecondPerStock) {
    if (ticksPerSecondPerStock.isNaN ||
        ticksPerSecondPerStock < MarketConfig.minTicksPerSecondPerStock ||
        ticksPerSecondPerStock > MarketConfig.maxTicksPerSecondPerStock) {
      return const Err(
        ValidationFailure(
          'Tick rate must be between '
          '${MarketConfig.minTicksPerSecondPerStock} and '
          '${MarketConfig.maxTicksPerSecondPerStock} per stock',
        ),
      );
    }
    _repository.setTicksPerSecondPerStock(ticksPerSecondPerStock);
    return Success(_repository.feedStatus);
  }
}

final class SetFeedPaused implements SyncUseCase<FeedStatus, bool> {
  const SetFeedPaused(this._repository);
  final MarketRepository _repository;

  @override
  Result<FeedStatus> call(bool paused) {
    _repository.setPaused(paused);
    return Success(_repository.feedStatus);
  }
}
