import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/error/failures.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/watchlist/data/datasources/watchlist_local_datasource.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';

void main() {
  const known = {'RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK', 'SBIN'};
  const key = WatchlistLocalDataSource.storageKey;

  WatchlistRepositoryImpl repositoryOn(KeyValueStore store) =>
      WatchlistRepositoryImpl(
        local: WatchlistLocalDataSource(store),
        knownSymbols: known,
      );

  test('first launch seeds and persists the default watchlist', () async {
    final store = InMemoryKeyValueStore();
    final repository = repositoryOn(store);
    await pumpEventQueue();

    expect(repository.watchlists.single.name, 'My Watchlist');
    expect(store.read(key), isNotNull);
  });

  test('saved watchlists survive a restart in order', () async {
    final store = InMemoryKeyValueStore();
    repositoryOn(store).save([
      Watchlist(id: 'a', name: 'Banks', symbols: const ['SBIN', 'HDFCBANK']),
      Watchlist(id: 'b', name: 'IT', symbols: const ['TCS', 'INFY']),
    ]);
    await pumpEventQueue();

    final restarted = repositoryOn(store);
    expect(restarted.watchlists.map((w) => w.name), ['Banks', 'IT']);
    expect(restarted.watchlists.first.symbols, ['SBIN', 'HDFCBANK']);
  });

  test('corrupt data falls back to defaults and reports a failure', () async {
    final store = InMemoryKeyValueStore({key: '{not json'});
    final repository = repositoryOn(store);

    expect(repository.watchlists.single.name, 'My Watchlist');
    expect(await repository.failures.first, isA<StorageFailure>());
  });

  test('unknown and duplicate symbols are dropped on load', () {
    final store = InMemoryKeyValueStore({
      key: jsonEncode({
        'version': 1,
        'watchlists': [
          {
            'id': 'a',
            'name': 'Mixed',
            'symbols': ['TCS', 'DELISTED', 'TCS', 'SBIN'],
          },
        ],
      }),
    });
    expect(repositoryOn(store).watchlists.single.symbols, ['TCS', 'SBIN']);
  });

  test('write failures are reported on the failures stream', () async {
    final repository = repositoryOn(_FailingStore());
    expect(await repository.failures.first, isA<StorageFailure>());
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
