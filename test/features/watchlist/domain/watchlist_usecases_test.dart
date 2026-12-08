import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/error/failures.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/data/datasources/stock_universe_local_datasource.dart';
import 'package:trading_app/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app/features/watchlist/data/datasources/watchlist_local_datasource.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_usecases.dart';
import 'package:trading_app/features/watchlist/domain/watchlist_rules.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/manual_feed.dart';

void main() {
  late WatchlistRepositoryImpl repository;
  late MarketRepositoryImpl market;
  const defaultId = WatchlistRepositoryImpl.defaultWatchlistId;

  setUp(() {
    market = MarketRepositoryImpl(
      feed: ManualFeed(),
      universe: const StockUniverseLocalDataSource(),
    );
    repository = WatchlistRepositoryImpl(
      local: WatchlistLocalDataSource(InMemoryKeyValueStore()),
      knownSymbols: market.stocks.map((s) => s.symbol).toSet(),
    );
  });

  group('Watchlist entity', () {
    final list = Watchlist(id: 'a', name: 'A', symbols: const ['X', 'Y', 'Z']);

    test('moves a stock to the target index', () {
      expect(list.withStockMoved(0, 2).symbols, ['Y', 'Z', 'X']);
      expect(list.withStockMoved(2, 0).symbols, ['Z', 'X', 'Y']);
    });

    test('adds at an index and removes', () {
      expect(list.withStock('W', index: 1).symbols, ['X', 'W', 'Y', 'Z']);
      expect(list.withoutStock('Y').symbols, ['X', 'Z']);
    });

    test('symbols list cannot be mutated from outside', () {
      expect(() => list.symbols.add('Q'), throwsUnsupportedError);
    });
  });

  group('CreateWatchlist', () {
    late CreateWatchlist create;
    setUp(() => create = CreateWatchlist(repository, SequentialIdGenerator()));

    test('creates an empty watchlist with a trimmed name', () {
      final created = create('  Banks ').valueOrNull!;
      expect(created.name, 'Banks');
      expect(created.isEmpty, isTrue);
      expect(repository.watchlists.last, created);
    });

    test('rejects empty, too long and duplicate (case-insensitive) names', () {
      expect(create('   ').failureOrNull, isA<WatchlistNameFailure>());
      expect(create('x' * 31).failureOrNull, isA<WatchlistNameFailure>());
      expect(create('my watchlist').failureOrNull, isA<WatchlistNameFailure>());
    });

    test('enforces the maximum number of watchlists', () {
      for (var i = 1; i < WatchlistRules.maxWatchlists; i++) {
        expect(create('List $i').isSuccess, isTrue);
      }
      expect(
        create('One too many').failureOrNull,
        isA<WatchlistLimitFailure>(),
      );
    });
  });

  test('RenameWatchlist allows keeping its own name but not another one', () {
    final created = CreateWatchlist(repository, SequentialIdGenerator())('IT')
        .valueOrNull!;
    final rename = RenameWatchlist(repository);
    expect(
      rename(RenameWatchlistParams(watchlistId: created.id, name: 'it'))
          .isSuccess,
      isTrue,
    );
    expect(
      rename(
        RenameWatchlistParams(watchlistId: created.id, name: 'My Watchlist'),
      ).failureOrNull,
      isA<WatchlistNameFailure>(),
    );
    expect(
      rename(const RenameWatchlistParams(watchlistId: 'missing', name: 'Q'))
          .failureOrNull,
      isA<WatchlistNotFoundFailure>(),
    );
  });

  test('DeleteWatchlist removes it, even the last one', () {
    final result = DeleteWatchlist(repository)(defaultId);
    expect(result.valueOrNull, isEmpty);
    expect(
      DeleteWatchlist(repository)(defaultId).failureOrNull,
      isA<WatchlistNotFoundFailure>(),
    );
  });

  group('AddStockToWatchlist', () {
    late AddStockToWatchlist add;
    setUp(() => add = AddStockToWatchlist(repository, market));

    test('appends a stock, or inserts at an index', () {
      add(const AddStockParams(watchlistId: defaultId, symbol: 'SBIN'));
      add(
        const AddStockParams(watchlistId: defaultId, symbol: 'ITC', index: 0),
      );
      expect(repository.watchlists.first.symbols.first, 'ITC');
      expect(repository.watchlists.first.symbols.last, 'SBIN');
    });

    test('rejects duplicates and unknown symbols', () {
      expect(
        add(const AddStockParams(watchlistId: defaultId, symbol: 'TCS'))
            .failureOrNull,
        isA<DuplicateStockFailure>(),
      );
      expect(
        add(const AddStockParams(watchlistId: defaultId, symbol: 'NOPE'))
            .failureOrNull,
        isA<UnknownStockFailure>(),
      );
    });
  });

  test('RemoveStockFromWatchlist removes the symbol', () {
    RemoveStockFromWatchlist(repository)(
      const RemoveStockParams(watchlistId: defaultId, symbol: 'TCS'),
    );
    expect(repository.watchlists.first.contains('TCS'), isFalse);
  });

  test('ReorderWatchlistStocks moves and validates positions', () {
    final reorder = ReorderWatchlistStocks(repository);
    reorder(const ReorderStocksParams(watchlistId: defaultId, from: 0, to: 2));
    expect(repository.watchlists.first.symbols, [
      'TCS',
      'INFY',
      'RELIANCE',
      'HDFCBANK',
      'ICICIBANK',
    ]);
    expect(
      reorder(const ReorderStocksParams(watchlistId: defaultId, from: 0, to: 9))
          .failureOrNull,
      isA<ValidationFailure>(),
    );
  });

  test('ResetWatchlists restores the defaults', () {
    DeleteWatchlist(repository)(defaultId);
    final result = ResetWatchlists(repository)(noParams);
    expect(result.valueOrNull!.single.name, 'My Watchlist');
  });
}
