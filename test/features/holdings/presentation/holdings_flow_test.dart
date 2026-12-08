import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/di/injection_container.dart';
import 'package:trading_app/core/scheduling/flush_scheduler.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/market/presentation/pages/explore_page.dart';
import 'package:trading_app/features/portfolio/domain/entities/order_side.dart';
import 'package:trading_app/features/portfolio/domain/usecases/portfolio_usecases.dart';

import '../../../helpers/manual_feed.dart';

/// The text shown by the widget with [key] (a Text, or one wrapping a Text).
String text(Key key) {
  final finder = find.byKey(key);
  final widget = finder.evaluate().single.widget;
  if (widget is Text) return widget.data!;
  final inner = find.descendant(of: finder, matching: find.byType(Text));
  return (inner.evaluate().first.widget as Text).data!;
}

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

  Future<void> buy(String symbol, int qty, int paise) async {
    feed.push(symbol, paise);
    await sl<PlaceMarketOrder>()(
      PlaceOrderParams(symbol: symbol, side: OrderSide.buy, quantity: qty),
    );
  }

  Future<void> tick(WidgetTester tester, String symbol, int paise) async {
    feed.push(symbol, paise);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
  }

  Future<void> openHoldings(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('section-holdings')));
    await tester.pumpAndSettle();
  }

  double top(WidgetTester tester, String symbol) =>
      tester.getTopLeft(find.byKey(ValueKey(symbol))).dy;

  testWidgets('shows an empty state with no holdings', (tester) async {
    await pumpApp(tester);
    await openHoldings(tester);
    expect(find.text('No holdings yet'), findsOneWidget);
    await tester.tap(find.text('Explore stocks'));
    await tester.pumpAndSettle();
    expect(find.byType(ExplorePage), findsOneWidget);
  });

  testWidgets('rows and totals follow live prices', (tester) async {
    await buy('INFY', 10, 150000);
    await buy('ITC', 100, 43000);
    await pumpApp(tester);
    await openHoldings(tester);

    expect(text(const ValueKey('summary-current')), '₹58,000.00');
    expect(text(const ValueKey('summary-invested')), '₹58,000.00');
    expect(find.text('10 sh · Avg 1,500.00'), findsOneWidget);

    await tick(tester, 'INFY', 151050);
    expect(text(const ValueKey('pnl-INFY')), '+₹105.00');
    expect(text(const ValueKey('summary-current')), '₹58,105.00');
    expect(text(const ValueKey('summary-pnl')), '+₹105.00');

    await tick(tester, 'ITC', 42900);
    expect(text(const ValueKey('pnl-ITC')), '-₹100.00');
    expect(text(const ValueKey('summary-pnl')), '+₹5.00');
  });

  testWidgets('sort by P&L; rows stay put on ticks until Re-sort', (
    tester,
  ) async {
    await buy('INFY', 10, 150000);
    await buy('ITC', 100, 43000);
    await pumpApp(tester);
    await openHoldings(tester);
    await tick(tester, 'INFY', 151000); // INFY +100, ITC 0

    await tester.tap(find.byKey(const ValueKey('holdings-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sort-pnl')));
    await tester.pumpAndSettle();
    expect(top(tester, 'INFY'), lessThan(top(tester, 'ITC')));
    expect(find.byKey(const ValueKey('holdings-resort')), findsNothing);

    await tick(tester, 'ITC', 43500); // ITC +500 now leads
    await tester.pumpAndSettle();
    expect(top(tester, 'INFY'), lessThan(top(tester, 'ITC')));
    expect(find.byKey(const ValueKey('holdings-resort')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('holdings-resort')));
    await tester.pumpAndSettle();
    expect(top(tester, 'ITC'), lessThan(top(tester, 'INFY')));
    expect(find.byKey(const ValueKey('holdings-resort')), findsNothing);
  });

  testWidgets('tap a holding → SELL ticket → sell all → row disappears', (
    tester,
  ) async {
    await buy('INFY', 10, 150000);
    await buy('ITC', 100, 43000);
    await pumpApp(tester);
    await openHoldings(tester);

    await tester.tap(find.byKey(const ValueKey('INFY')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MAX'));
    await tester.pump();
    expect(find.text('SELL 10 INFY @ MARKET'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('submit-order')));
    await tester.pumpAndSettle();
    expect(find.text('Order executed'), findsOneWidget);

    await tester.tap(find.text('View holdings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('INFY')), findsNothing);
    expect(find.byKey(const ValueKey('ITC')), findsOneWidget);
  });
}
