import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/di/injection_container.dart';
import 'package:trading_app/core/scheduling/flush_scheduler.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/holdings/presentation/pages/holdings_page.dart';
import 'package:trading_app/features/market/presentation/widgets/live_quote_tile.dart';
import 'package:trading_app/features/portfolio/presentation/pages/orders_page.dart';

import '../../helpers/manual_feed.dart';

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

  Finder row(String symbol) =>
      find.byWidgetPredicate((w) => w is LiveQuoteTile && w.symbol == symbol);

  Future<void> tick(WidgetTester tester, String symbol, int paise) async {
    feed.push(symbol, paise);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets(
    'tap a row → ticket pre-filled → buy → confirmation → holdings → orders',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const TradingApp());
      await tester.pump();

      await tester.tap(row('INFY'));
      await tester.pumpAndSettle();
      expect(find.text('Infosys'), findsOneWidget);
      expect(find.text('₹1,532.70'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('quantity-field')),
        '10',
      );
      await tester.pump();
      expect(find.text('BUY 10 INFY @ MARKET'), findsOneWidget);
      expect(find.text('₹15,327.00'), findsOneWidget);

      // The LTP and projected value update while the form is open.
      await tick(tester, 'INFY', 154000);
      expect(find.text('₹1,540.00'), findsOneWidget);
      expect(find.text('₹15,400.00'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('submit-order')));
      await tester.pumpAndSettle();

      expect(find.text('Order executed'), findsOneWidget);
      expect(find.text('BUY · 10 INFY @ ₹1,540.00'), findsOneWidget);
      expect(find.text('₹9,84,600.00'), findsOneWidget); // balance after

      await tester.tap(find.text('View holdings'));
      await tester.pumpAndSettle();
      expect(find.byType(HoldingsPage), findsOneWidget);
      expect(find.text('10 sh · Avg 1,540.00'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('section-orders')));
      await tester.pumpAndSettle();
      expect(find.byType(OrdersPage), findsOneWidget);
      expect(find.text('10 @ 1,540.00'), findsOneWidget);
      expect(find.text('₹9,84,600.00'), findsOneWidget);
    },
  );

  testWidgets('insufficient funds blocks submit with a clear error', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const TradingApp());
    await tester.pump();
    await tester.tap(row('TCS'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('quantity-field')), '300');
    await tester.pump();

    expect(
      find.text('Insufficient funds: need ₹1,43,615.00 more'),
      findsOneWidget,
    );
    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey('submit-order')),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('wallet and order history survive a restart', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const TradingApp());
    await tester.pump();
    await tester.tap(row('ITC'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('quantity-field')), '100');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('submit-order')));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () => configureDependencies(
        keyValueStore: store,
        marketFeed: ManualFeed(),
        flushScheduler: const TimerFlushScheduler(),
      ),
    );
    await tester.pumpWidget(const TradingApp());
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('section-orders')));
    await tester.pumpAndSettle();

    expect(find.text('100 @ 432.85'), findsOneWidget);
    expect(find.text('₹9,56,715.00'), findsOneWidget); // 10,00,000 − 43,285
  });
}
