import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/error/failures.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/result/result.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/portfolio/data/datasources/portfolio_local_datasource.dart';
import 'package:trading_app/features/portfolio/data/repositories/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/domain/entities/order_side.dart';
import 'package:trading_app/features/portfolio/domain/entities/portfolio.dart';

void main() {
  const key = PortfolioLocalDataSource.storageKey;

  PortfolioRepositoryImpl repositoryOn(KeyValueStore store) =>
      PortfolioRepositoryImpl(local: PortfolioLocalDataSource(store));

  Portfolio afterTrades() {
    var p = Portfolio.initial();
    p = p
        .execute(
          orderId: 'A',
          symbol: 'TCS',
          side: OrderSide.buy,
          quantity: 3,
          price: Money.parse('3812.05'),
          placedAt: DateTime.utc(2026, 12, 8, 9, 30),
        )
        .$1;
    return p
        .execute(
          orderId: 'B',
          symbol: 'TCS',
          side: OrderSide.sell,
          quantity: 1,
          price: Money.parse('3820.00'),
          placedAt: DateTime.utc(2026, 12, 8, 9, 31),
        )
        .$1;
  }

  test('starts with the initial portfolio', () {
    expect(
      repositoryOn(InMemoryKeyValueStore()).portfolio,
      Portfolio.initial(),
    );
  });

  test('balance, holdings and orders survive a restart exactly', () async {
    final store = InMemoryKeyValueStore();
    final expected = afterTrades();
    expect(await repositoryOn(store).commit(expected), isA<Success<Object>>());

    final restored = repositoryOn(store).portfolio;
    expect(restored.balance, expected.balance);
    expect(restored.holdings, expected.holdings);
    expect(restored.orders.map((o) => o.id), ['B', 'A']);
    expect(
      restored.orders.first.realizedPnl,
      expected.orders.first.realizedPnl,
    );
    expect(
      restored.orders.first.placedAt.isAtSameMomentAs(
        expected.orders.first.placedAt,
      ),
      isTrue,
    );
  });

  test(
    'corrupt data falls back to the initial portfolio and reports it',
    () async {
      for (final raw in [
        'nope',
        '{"version":1,"balancePaise":-1,"holdings":[],"orders":[]}',
        '{"version":1,"balancePaise":5,"holdings":[{"symbol":"TCS","quantity":0,"investedPaise":1}],"orders":[]}',
        '{"version":99}',
      ]) {
        final repository = repositoryOn(InMemoryKeyValueStore({key: raw}));
        expect(repository.portfolio, Portfolio.initial(), reason: raw);
        expect(await repository.failures.first, isA<StorageFailure>());
      }
    },
  );

  test('a failed save rolls the change back', () async {
    final repository = repositoryOn(_FailingStore());
    final changes = <Portfolio>[];
    repository.watch().listen(changes.add);

    final result = await repository.commit(afterTrades());

    expect(result.failureOrNull, isA<StorageFailure>());
    expect(repository.portfolio, Portfolio.initial());
    expect(changes.last, Portfolio.initial());
  });
}

class _FailingStore implements KeyValueStore {
  @override
  String? read(String key) => null;

  @override
  Future<void> write(String key, String value) async =>
      throw Exception('disk full');

  @override
  Future<void> delete(String key) async {}
}
