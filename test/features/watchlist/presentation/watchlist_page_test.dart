import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/di/injection_container.dart';
import 'package:trading_app/core/scheduling/flush_scheduler.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/market/presentation/widgets/live_quote_tile.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';
import 'package:trading_app/features/watchlist/presentation/pages/watchlist_page.dart';

import '../../../helpers/manual_feed.dart';

void main() {
  late ManualFeed feed;
  late InMemoryKeyValueStore store;

  setUp(() async {
    feed = ManualFeed();
    store = InMemoryKeyValueStore();
    await configureDependencies(
      keyValueStore: store,
      marketFeed: feed,
      flushScheduler: const TimerFlushScheduler(),
    );
  });

  Future<void> openWatchlists(WidgetTester tester) async {
    await tester.pumpWidget(const TradingApp());
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('section-watchlists')));
    await tester.pumpAndSettle();
  }

  Future<void> tick(WidgetTester tester, String symbol, int paise) async {
    feed.push(symbol, paise);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
  }

  WatchlistBloc blocOf(WidgetTester tester) =>
      tester.element(find.byType(WatchlistPage)).read<WatchlistBloc>();

  Finder rowOf(String symbol) =>
      find.byWidgetPredicate((w) => w is LiveQuoteTile && w.symbol == symbol);

  /// The LTP text shown inside [symbol]'s row.
  void expectRowPrice(String symbol, String price) {
    expect(
      find.descendant(of: rowOf(symbol), matching: find.text(price)),
      findsOneWidget,
      reason: '$symbol row should show $price',
    );
  }

  List<String> visibleOrder(WidgetTester tester) {
    final tiles = tester
        .widgetList<LiveQuoteTile>(find.byType(LiveQuoteTile))
        .toList();
    tiles.sort(
      (a, b) => tester
          .getTopLeft(rowOf(a.symbol))
          .dy
          .compareTo(tester.getTopLeft(rowOf(b.symbol)).dy),
    );
    return [for (final t in tiles) t.symbol];
  }

  testWidgets('shows the default watchlist with live prices', (tester) async {
    await openWatchlists(tester);

    expect(find.text('My Watchlist'), findsOneWidget);
    expect(visibleOrder(tester), [
      'RELIANCE',
      'TCS',
      'INFY',
      'HDFCBANK',
      'ICICIBANK',
    ]);
    expectRowPrice('TCS', '3,812.05');
  });

  testWidgets(
    'after reordering, each row keeps showing its own stock\'s ticks',
    (tester) async {
      await openWatchlists(tester);
      final bloc = blocOf(tester);
      final id = bloc.state.selectedId!;

      bloc.add(WatchlistStocksReordered(watchlistId: id, from: 0, to: 2));
      await tester.pumpAndSettle();
      expect(visibleOrder(tester), [
        'TCS',
        'INFY',
        'RELIANCE',
        'HDFCBANK',
        'ICICIBANK',
      ]);

      await tick(tester, 'RELIANCE', 300000);
      await tick(tester, 'TCS', 380000);

      expectRowPrice('RELIANCE', '3,000.00');
      expectRowPrice('TCS', '3,800.00');
      expectRowPrice('INFY', '1,532.70'); // untouched
      await tester.pump(const Duration(seconds: 1));
    },
  );

  testWidgets('swipe removes a stock, undo puts it back in place', (
    tester,
  ) async {
    await openWatchlists(tester);

    await tester.drag(rowOf('INFY'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(rowOf('INFY'), findsNothing);
    expect(find.text('INFY removed from My Watchlist'), findsOneWidget);

    // A removed stock no longer renders or receives ticks.
    await tick(tester, 'INFY', 150000);
    expect(
      find.descendant(
        of: find.byType(LiveQuoteTile),
        matching: find.text('1,500.00'),
      ),
      findsNothing,
    );

    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    expect(visibleOrder(tester), [
      'RELIANCE',
      'TCS',
      'INFY',
      'HDFCBANK',
      'ICICIBANK',
    ]);
    expectRowPrice('INFY', '1,500.00');
  });

  testWidgets('creating a watchlist shows the empty state, '
      'and the picker adds stocks', (tester) async {
    await openWatchlists(tester);

    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'my watchlist');
    await tester.pump();
    expect(
      find.text('A watchlist named "my watchlist" already exists'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'Banks');
    await tester.pump();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('No stocks in "Banks" yet'), findsOneWidget);

    await tester.tap(find.text('Add stocks'));
    await tester.pumpAndSettle();
    for (final symbol in ['RELIANCE', 'SBIN']) {
      await tester.ensureVisible(find.byTooltip('Add $symbol'));
      await tester.tap(find.byTooltip('Add $symbol'));
      await tester.pump();
    }
    expect(find.byTooltip('Add SBIN'), findsNothing); // now shows ✓
    expect(blocOf(tester).state.selected!.symbols, ['RELIANCE', 'SBIN']);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(visibleOrder(tester), ['RELIANCE', 'SBIN']);
  });

  testWidgets('the picker toggles: the check mark removes a stock again, '
      'rows are tappable and the header counts', (tester) async {
    await openWatchlists(tester);
    final bloc = blocOf(tester);
    final before = bloc.state.selected!.symbols;

    await tester.tap(find.text('Add stocks'));
    await tester.pumpAndSettle();
    expect(find.text('${before.length} of 10 in this list'), findsOneWidget);

    // A stock already in the list offers Remove, and tapping it undoes.
    final first = before.first;
    await tester.tap(find.byTooltip('Remove $first'));
    await tester.pump();
    expect(bloc.state.selected!.symbols, isNot(contains(first)));
    expect(find.byTooltip('Add $first'), findsOneWidget);
    expect(
      find.text('${before.length - 1} of 10 in this list'),
      findsOneWidget,
    );

    // Tapping the row itself adds it back.
    await tester.tap(
      find.descendant(
        of: find.byKey(ValueKey(first)),
        matching: find.text(first),
      ),
    );
    await tester.pump();
    expect(bloc.state.selected!.symbols, contains(first));
    expect(find.text('${before.length} of 10 in this list'), findsOneWidget);
  });

  testWidgets('two watchlists with the same stock show identical prices', (
    tester,
  ) async {
    await openWatchlists(tester);
    final bloc = blocOf(tester);
    final firstId = bloc.state.selectedId!;
    bloc.add(const WatchlistCreated('Energy'));
    await tester.pump();
    final secondId = bloc.state.selectedId!;
    bloc.add(WatchlistStockAdded(watchlistId: secondId, symbol: 'RELIANCE'));
    await tester.pumpAndSettle();

    await tick(tester, 'RELIANCE', 296000);
    expectRowPrice('RELIANCE', '2,960.00');

    bloc.add(WatchlistSelected(firstId));
    await tester.pumpAndSettle();
    expectRowPrice('RELIANCE', '2,960.00');
  });

  testWidgets('deleting the last watchlist shows the create empty state', (
    tester,
  ) async {
    await openWatchlists(tester);

    await tester.tap(find.byTooltip('Watchlist options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Create your first watchlist'), findsOneWidget);
  });

  testWidgets('changes survive an app restart', (tester) async {
    await openWatchlists(tester);
    final bloc = blocOf(tester);
    final id = bloc.state.selectedId!;
    bloc
      ..add(WatchlistStockRemoved(watchlistId: id, symbol: 'TCS'))
      ..add(WatchlistStocksReordered(watchlistId: id, from: 3, to: 0));
    await tester.pumpAndSettle();

    // Restart: new dependency graph on the same storage.
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () => configureDependencies(
        keyValueStore: store,
        marketFeed: ManualFeed(),
        flushScheduler: const TimerFlushScheduler(),
      ),
    );
    await openWatchlists(tester);

    expect(visibleOrder(tester), ['ICICIBANK', 'RELIANCE', 'INFY', 'HDFCBANK']);
  });
}
