import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/holdings/data/datasources/holdings_preferences_local_datasource.dart';
import 'package:trading_app/features/holdings/data/repositories/holdings_preferences_repository_impl.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';

void main() {
  HoldingsPreferencesRepositoryImpl repositoryOn(KeyValueStore store) =>
      HoldingsPreferencesRepositoryImpl(
        local: HoldingsPreferencesLocalDataSource(store),
      );

  test('defaults to symbol A→Z', () {
    expect(repositoryOn(InMemoryKeyValueStore()).sort, HoldingsSort.initial);
  });

  test('a saved sort survives a restart', () async {
    final store = InMemoryKeyValueStore();
    const sort = HoldingsSort(HoldingsSortField.pnlPercent, descending: false);
    repositoryOn(store).saveSort(sort);
    await Future<void>.delayed(Duration.zero);
    expect(repositoryOn(store).sort, sort);
  });

  test('unreadable or unknown values fall back to the default', () {
    for (final raw in [
      'not json',
      '{"field":"gone","descending":true}',
      '{"field":"pnl"}',
    ]) {
      final store = InMemoryKeyValueStore({
        HoldingsPreferencesLocalDataSource.storageKey: raw,
      });
      expect(repositoryOn(store).sort, HoldingsSort.initial, reason: raw);
    }
  });
}
