import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/error/failures.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/features/market/data/datasources/mock_market_feed_datasource.dart';
import 'package:trading_app/features/market/data/datasources/stock_universe_local_datasource.dart';
import 'package:trading_app/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app/features/market/domain/usecases/market_usecases.dart';

void main() {
  final repository = MarketRepositoryImpl(
    feed: MockMarketFeedDataSource(),
    universe: const StockUniverseLocalDataSource(),
  );

  test('GetLatestQuote fails for an unknown symbol', () {
    final result = GetLatestQuote(repository)('NOPE');
    expect(result.failureOrNull, isA<PriceUnavailableFailure>());
  });

  test('GetStock finds a stock or fails', () {
    expect(GetStock(repository)('INFY').valueOrNull!.name, 'Infosys');
    expect(
      GetStock(repository)('NOPE').failureOrNull,
      isA<UnknownStockFailure>(),
    );
  });

  test('SetTickRate validates the range', () {
    final setRate = SetTickRate(repository);
    expect(setRate(0.1), isA<Err<Object>>());
    expect(setRate(100), isA<Err<Object>>());
    expect(setRate(double.nan), isA<Err<Object>>());
    expect(setRate(5).valueOrNull!.ticksPerSecondPerStock, 5);
  });
}
