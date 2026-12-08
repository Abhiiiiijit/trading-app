import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/error/failures.dart';
import 'package:trading_app/features/market/data/datasources/stock_universe_local_datasource.dart';
import 'package:trading_app/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app/features/market/domain/usecases/market_usecases.dart';
import 'package:trading_app/features/settings/presentation/cubit/debug_settings_cubit.dart';

import '../../helpers/manual_feed.dart';

void main() {
  late ManualFeed feed;
  late DebugSettingsCubit cubit;

  setUp(() {
    feed = ManualFeed();
    final repository = MarketRepositoryImpl(
      feed: feed,
      universe: const StockUniverseLocalDataSource(),
    );
    cubit = DebugSettingsCubit(
      getFeedStatus: GetFeedStatus(repository),
      setTickRate: SetTickRate(repository),
      setFeedPaused: SetFeedPaused(repository),
    );
  });

  tearDown(() => cubit.close());

  test('changes the feed tick rate', () {
    cubit.setTickRate(10);
    expect(feed.ticksPerSecondPerStock, 10);
    expect(cubit.state.ticksPerSecondPerStock, 10);
  });

  test('rejects an invalid rate without touching the feed', () {
    cubit.setTickRate(500);
    expect(feed.ticksPerSecondPerStock, 2);
    expect(cubit.state.error, isA<ValidationFailure>());
  });

  test('pauses and resumes the feed', () {
    cubit.setPaused(true);
    expect(feed.isPaused, isTrue);
    expect(cubit.state.isPaused, isTrue);
    cubit.setPaused(false);
    expect(feed.isPaused, isFalse);
  });

  test('toggles the performance overlay', () {
    cubit.setShowPerformanceOverlay(true);
    expect(cubit.state.showPerformanceOverlay, isTrue);
  });
}
