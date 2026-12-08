import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/market/data/datasources/stock_universe_local_datasource.dart';
import 'package:trading_app/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app/features/watchlist/data/datasources/watchlist_local_datasource.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watchlist_usecases.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/manual_feed.dart';

void main() {
  WatchlistBloc build() {
    final market = MarketRepositoryImpl(
      feed: ManualFeed(),
      universe: const StockUniverseLocalDataSource(),
    );
    final repository = WatchlistRepositoryImpl(
      local: WatchlistLocalDataSource(InMemoryKeyValueStore()),
      knownSymbols: {for (final s in market.stocks) s.symbol},
    );
    return WatchlistBloc(
      getWatchlists: GetWatchlists(repository),
      watchFailures: WatchWatchlistFailures(repository),
      validateName: ValidateWatchlistName(repository),
      create: CreateWatchlist(repository, SequentialIdGenerator()),
      rename: RenameWatchlist(repository),
      delete: DeleteWatchlist(repository),
      addStock: AddStockToWatchlist(repository, market),
      removeStock: RemoveStockFromWatchlist(repository),
      reorder: ReorderWatchlistStocks(repository),
      reset: ResetWatchlists(repository),
    );
  }

  test('starts with the default watchlist selected', () {
    final bloc = build();
    expect(bloc.state.selected!.name, 'My Watchlist');
    bloc.close();
  });

  blocTest<WatchlistBloc, WatchlistState>(
    'creating selects the new watchlist',
    build: build,
    act: (bloc) => bloc.add(const WatchlistCreated('Banks')),
    verify: (bloc) {
      expect(bloc.state.watchlists, hasLength(2));
      expect(bloc.state.selected!.name, 'Banks');
    },
  );

  blocTest<WatchlistBloc, WatchlistState>(
    'an invalid action emits a message and changes nothing',
    build: build,
    act: (bloc) => bloc.add(
      const WatchlistStockAdded(watchlistId: 'default', symbol: 'TCS'),
    ),
    verify: (bloc) {
      expect(bloc.state.message!.text, 'TCS is already in My Watchlist');
      expect(bloc.state.watchlists.single.symbols, hasLength(5));
    },
  );

  blocTest<WatchlistBloc, WatchlistState>(
    'deleting the selected watchlist selects its neighbour',
    build: build,
    act: (bloc) => bloc
      ..add(const WatchlistCreated('A'))
      ..add(const WatchlistCreated('B'))
      ..add(const WatchlistSelected('WL-1'))
      ..add(const WatchlistDeleted('WL-1')),
    verify: (bloc) {
      expect(bloc.state.watchlists.map((w) => w.name), ['My Watchlist', 'B']);
      expect(bloc.state.selected!.name, 'B');
    },
  );

  test('validateName returns inline errors', () {
    final bloc = build();
    expect(bloc.validateName(''), "Name can't be empty");
    expect(bloc.validateName('Banks'), isNull);
    expect(bloc.validateName('my watchlist', excludingId: 'default'), isNull);
    bloc.close();
  });
}
