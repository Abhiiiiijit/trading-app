import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/app/navigation/home_tab_cubit.dart';
import 'package:trading_app/core/di/injection_container.dart';
import 'package:trading_app/core/scheduling/flush_scheduler.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/market/presentation/cubit/recently_viewed_cubit.dart';
import 'package:trading_app/features/market/presentation/pages/explore_page.dart';
import 'package:trading_app/features/market/presentation/pages/search_page.dart';
import 'package:trading_app/features/market/presentation/widgets/live_quote_tile.dart';
import 'package:trading_app/features/settings/presentation/cubit/preferences_cubit.dart';
import 'package:trading_app/features/settings/presentation/pages/profile_page.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';

import '../helpers/manual_feed.dart';

void main() {
  late ManualFeed feed;

  setUp(() async {
    feed = ManualFeed();
    await configureDependencies(
      keyValueStore: InMemoryKeyValueStore(),
      marketFeed: feed,
      flushScheduler: const TimerFlushScheduler(),
    );
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const TradingApp());
    await tester.pump();
  }

  Future<void> tick(WidgetTester tester, String symbol, int paise) async {
    feed.push(symbol, paise);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
  }

  BuildContext appContext(WidgetTester tester) =>
      tester.element(find.byType(Navigator).first);

  group('RecentlyViewedCubit', () {
    test('keeps the newest first, without duplicates, up to the limit', () {
      final cubit = RecentlyViewedCubit()
        ..viewed('TCS')
        ..viewed('INFY')
        ..viewed('TCS');
      expect(cubit.state, ['TCS', 'INFY']);
      for (final s in ['A', 'B', 'C', 'D', 'E']) {
        cubit.viewed(s);
      }
      expect(cubit.state, ['E', 'D', 'C', 'B', 'A']);
    });
  });

  testWidgets('bottom bar switches to Profile and back, keeping the section', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(ExplorePage), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('section-orders')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('Demo Trader'), findsOneWidget);
    expect(find.text('₹10,00,000.00'), findsWidgets);

    await tester.tap(find.text('Stocks').last);
    await tester.pumpAndSettle();
    expect(
      appContext(tester).read<HomeTabCubit>().state.section,
      StocksSection.orders,
    );
  });

  testWidgets('top movers follow the day\'s change', (tester) async {
    await pumpApp(tester);
    expect(find.text('No stock is up on the day yet.'), findsOneWidget);

    await tick(tester, 'ITC', 50000); // well above its close
    await tick(tester, 'TCS', 300000); // well below
    expect(find.byKey(const ValueKey('mover-ITC')), findsOneWidget);
    expect(find.byKey(const ValueKey('mover-TCS')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('movers-losers')));
    await tester.pump();
    expect(find.byKey(const ValueKey('mover-TCS')), findsOneWidget);
    expect(find.byKey(const ValueKey('mover-ITC')), findsNothing);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Gainers/Losers chips show no tick', (tester) async {
    await pumpApp(tester);
    final chips = tester.widgetList<ChoiceChip>(
      find.descendant(
        of: find.byKey(const ValueKey('movers-gainers')),
        matching: find.byType(ChoiceChip),
      ),
    );
    expect(chips, isNotEmpty);
    expect(chips.every((c) => c.showCheckmark == false), isTrue);
    expect(find.byIcon(Icons.check), findsNothing);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('opening a ticket adds the stock to Recently viewed', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Recently viewed'), findsNothing);

    await tester.tap(
      find.byWidgetPredicate((w) => w is LiveQuoteTile && w.symbol == 'INFY'),
    );
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Recently viewed'), findsOneWidget);
    expect(find.byKey(const ValueKey('recent-INFY')), findsOneWidget);
  });

  testWidgets('search filters by symbol or name and adds to the watchlist', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('open-search')));
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('search-field')), 'bank');
    await tester.pump();
    expect(find.text('4 RESULTS'), findsOneWidget); // HDFC, ICICI, SBI, Axis
    expect(find.byKey(const ValueKey('result-AXISBANK')), findsOneWidget);
    expect(find.byKey(const ValueKey('result-TCS')), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('search-field')), 'state');
    await tester.pump();
    expect(find.byKey(const ValueKey('result-SBIN')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('watch-SBIN')));
    await tester.pump();
    final watchlist = appContext(tester).read<WatchlistBloc>().state.selected!;
    expect(watchlist.symbols, contains('SBIN'));
    expect(find.text('SBIN added to ${watchlist.name}'), findsOneWidget);
  });

  testWidgets('edit profile saves the name and derives initials', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('edit-profile')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('profile-name')),
      'Asha Rao',
    );
    await tester.pump();
    expect(find.text('AR'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('save-profile')));
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('Asha Rao'), findsOneWidget);
    expect(
      appContext(tester).read<PreferencesCubit>().state.profile.initials,
      'AR',
    );
  });

  testWidgets('Appearance switches theme and the glass effect', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('theme-dark')));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Glass effect'))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.byKey(const ValueKey('glass-effect')));
    await tester.pumpAndSettle();
    expect(
      appContext(tester).read<PreferencesCubit>().state.appearance.glass,
      isFalse,
    );
  });
}
