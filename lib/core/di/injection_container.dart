import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/holdings/data/datasources/holdings_preferences_local_datasource.dart';
import '../../features/holdings/data/repositories/holdings_preferences_repository_impl.dart';
import '../../features/holdings/domain/repositories/holdings_preferences_repository.dart';
import '../../features/holdings/domain/usecases/holdings_usecases.dart';
import '../../features/holdings/presentation/bloc/holdings_bloc.dart';
import '../../features/market/data/datasources/market_feed_datasource.dart';
import '../../features/market/data/datasources/mock_market_feed_datasource.dart';
import '../../features/market/data/datasources/stock_universe_local_datasource.dart';
import '../../features/market/data/datasources/websocket_market_feed_datasource.dart';
import '../../features/market/data/repositories/market_repository_impl.dart';
import '../../features/market/domain/repositories/market_repository.dart';
import '../../features/market/domain/usecases/market_usecases.dart';
import '../../features/market/presentation/bloc/market_bloc.dart';
import '../../features/market/domain/entities/stock.dart';
import '../../features/order_ticket/presentation/cubit/order_ticket_cubit.dart';
import '../../features/portfolio/data/datasources/portfolio_local_datasource.dart';
import '../../features/portfolio/data/repositories/portfolio_repository_impl.dart';
import '../../features/portfolio/domain/entities/order_side.dart';
import '../../features/portfolio/domain/repositories/portfolio_repository.dart';
import '../../features/portfolio/domain/usecases/portfolio_usecases.dart';
import '../../features/portfolio/presentation/bloc/portfolio_bloc.dart';
import '../../features/settings/data/datasources/preferences_local_datasource.dart';
import '../../features/settings/data/repositories/preferences_repository_impl.dart';
import '../../features/settings/domain/repositories/preferences_repository.dart';
import '../../features/settings/domain/usecases/preferences_usecases.dart';
import '../../features/settings/presentation/cubit/debug_settings_cubit.dart';
import '../../features/settings/presentation/cubit/preferences_cubit.dart';
import '../../features/watchlist/data/datasources/watchlist_local_datasource.dart';
import '../../features/watchlist/data/repositories/watchlist_repository_impl.dart';
import '../../features/watchlist/domain/repositories/watchlist_repository.dart';
import '../../features/watchlist/domain/usecases/watchlist_usecases.dart';
import '../../features/watchlist/presentation/bloc/watchlist_bloc.dart';
import '../config/backend_config.dart';
import '../scheduling/flush_scheduler.dart';
import '../storage/key_value_store.dart';
import '../utils/clock.dart';
import '../utils/id_generator.dart';

/// Service locator. Only the composition root (this file, `main.dart` and
/// the app widget) reads from it; everything else receives dependencies
/// through constructors.
final sl = GetIt.instance;

/// Wires data sources → repositories → use cases → blocs.
///
/// Parameters let tests substitute storage, the feed and the flush scheduler.
/// Without an explicit [marketFeed], the feed is the in-app mock unless
/// [backend] names a server (`--dart-define=BACKEND_URL=...`), in which case
/// prices come from its WebSocket.
Future<void> configureDependencies({
  KeyValueStore? keyValueStore,
  MarketFeedDataSource? marketFeed,
  BackendConfig backend = const BackendConfig.fromEnvironment(),
  FlushScheduler? flushScheduler,
  Clock? clock,
}) async {
  await sl.reset();

  // Core
  sl
    ..registerSingleton<KeyValueStore>(
      keyValueStore ??
          SharedPreferencesKeyValueStore(await SharedPreferences.getInstance()),
    )
    ..registerSingleton<Clock>(clock ?? const SystemClock())
    ..registerSingleton<IdGenerator>(TimeBasedIdGenerator())
    ..registerSingleton<FlushScheduler>(
      flushScheduler ?? const FrameFlushScheduler(),
    );

  _registerMarket(marketFeed ?? _defaultFeed(backend));
  _registerWatchlists();
  _registerPortfolio();
  _registerOrderTicket();
  _registerHoldings();
  _registerSettings();
}

MarketFeedDataSource _defaultFeed(BackendConfig backend) => backend.isEnabled
    ? WebSocketMarketFeedDataSource(uri: backend.marketSocketUri)
    : MockMarketFeedDataSource();

void _registerMarket(MarketFeedDataSource feed) {
  final repository = MarketRepositoryImpl(
    feed: feed,
    universe: const StockUniverseLocalDataSource(),
  )..start();

  sl
    ..registerSingleton<MarketRepository>(
      repository,
      dispose: (_) => repository.dispose(),
    )
    ..registerLazySingleton(() => GetStockUniverse(sl()))
    ..registerLazySingleton(() => GetStock(sl()))
    ..registerLazySingleton(() => WatchQuotes(sl()))
    ..registerLazySingleton(() => WatchSymbolQuote(sl()))
    ..registerLazySingleton(() => GetLatestQuote(sl()))
    ..registerLazySingleton(() => GetLatestQuotes(sl()))
    ..registerLazySingleton(() => GetFeedStatus(sl()))
    ..registerLazySingleton(() => SetTickRate(sl()))
    ..registerLazySingleton(() => SetFeedPaused(sl()))
    ..registerFactory(
      () => MarketBloc(
        getStockUniverse: sl(),
        getLatestQuotes: sl(),
        watchQuotes: sl(),
        flushScheduler: sl(),
      ),
    );
}

void _registerWatchlists() {
  sl
    ..registerSingleton<WatchlistRepository>(
      WatchlistRepositoryImpl(
        local: WatchlistLocalDataSource(sl()),
        knownSymbols: {
          for (final stock in sl<MarketRepository>().stocks) stock.symbol,
        },
      ),
    )
    ..registerLazySingleton(() => GetWatchlists(sl()))
    ..registerLazySingleton(() => WatchWatchlistFailures(sl()))
    ..registerLazySingleton(() => ValidateWatchlistName(sl()))
    ..registerLazySingleton(() => CreateWatchlist(sl(), sl()))
    ..registerLazySingleton(() => RenameWatchlist(sl()))
    ..registerLazySingleton(() => DeleteWatchlist(sl()))
    ..registerLazySingleton(() => AddStockToWatchlist(sl(), sl()))
    ..registerLazySingleton(() => RemoveStockFromWatchlist(sl()))
    ..registerLazySingleton(() => ReorderWatchlistStocks(sl()))
    ..registerLazySingleton(() => ResetWatchlists(sl()))
    ..registerFactory(
      () => WatchlistBloc(
        getWatchlists: sl(),
        watchFailures: sl(),
        validateName: sl(),
        create: sl(),
        rename: sl(),
        delete: sl(),
        addStock: sl(),
        removeStock: sl(),
        reorder: sl(),
        reset: sl(),
      ),
    );
}

void _registerPortfolio() {
  sl
    ..registerSingleton<PortfolioRepository>(
      PortfolioRepositoryImpl(local: PortfolioLocalDataSource(sl())),
    )
    ..registerLazySingleton(() => GetPortfolio(sl()))
    ..registerLazySingleton(() => WatchPortfolio(sl()))
    ..registerLazySingleton(() => WatchPortfolioFailures(sl()))
    ..registerLazySingleton(() => const CheckOrder())
    ..registerLazySingleton(() => const GetMaxOrderQuantity())
    ..registerLazySingleton(
      () => PlaceMarketOrder(
        market: sl(),
        portfolio: sl(),
        clock: sl(),
        ids: sl(),
      ),
    )
    ..registerLazySingleton(() => ResetPortfolio(sl()))
    ..registerFactory(
      () => PortfolioBloc(
        getPortfolio: sl(),
        watchPortfolio: sl(),
        watchFailures: sl(),
        resetPortfolio: sl(),
      ),
    );
}

void _registerOrderTicket() {
  sl.registerFactoryParam<OrderTicketCubit, Stock, OrderSide>(
    (stock, side) => OrderTicketCubit(
      stock: stock,
      side: side,
      getLatestQuote: sl(),
      watchSymbolQuote: sl(),
      getPortfolio: sl(),
      watchPortfolio: sl(),
      checkOrder: sl(),
      getMaxQuantity: sl(),
      placeOrder: sl(),
    ),
  );
}

void _registerHoldings() {
  sl
    ..registerSingleton<HoldingsPreferencesRepository>(
      HoldingsPreferencesRepositoryImpl(
        local: HoldingsPreferencesLocalDataSource(sl()),
      ),
    )
    ..registerLazySingleton(() => const BuildHoldingsView())
    ..registerLazySingleton(() => GetHoldingsSort(sl()))
    ..registerLazySingleton(() => SaveHoldingsSort(sl()))
    ..registerFactory(
      () => HoldingsBloc(
        getPortfolio: sl(),
        watchPortfolio: sl(),
        getLatestQuotes: sl(),
        watchQuotes: sl(),
        getSort: sl(),
        buildView: sl(),
        saveSort: sl(),
        flushScheduler: sl(),
      ),
    );
}

void _registerSettings() {
  sl
    ..registerFactory(
      () => DebugSettingsCubit(
        getFeedStatus: sl(),
        setTickRate: sl(),
        setFeedPaused: sl(),
      ),
    )
    ..registerSingleton<PreferencesRepository>(
      PreferencesRepositoryImpl(local: PreferencesLocalDataSource(sl())),
    )
    ..registerLazySingleton(() => GetAppearance(sl()))
    ..registerLazySingleton(() => SaveAppearance(sl()))
    ..registerLazySingleton(() => GetUserProfile(sl()))
    ..registerLazySingleton(() => UpdateUserProfile(sl()))
    ..registerFactory(
      () => PreferencesCubit(
        getAppearance: sl(),
        getProfile: sl(),
        saveAppearance: sl(),
        updateProfile: sl(),
      ),
    );
}
