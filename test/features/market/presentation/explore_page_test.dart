import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/di/injection_container.dart';
import 'package:trading_app/core/scheduling/flush_scheduler.dart';
import 'package:trading_app/core/storage/key_value_store.dart';

import 'package:trading_app/features/market/presentation/pages/explore_page.dart';
import 'package:trading_app/features/market/presentation/widgets/live_quote_tile.dart';

import '../../../helpers/manual_feed.dart';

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

  Finder inRow(String symbol, String text) => find.descendant(
    of: find.byWidgetPredicate((w) => w is LiveQuoteTile && w.symbol == symbol),
    matching: find.text(text),
  );

  testWidgets('shows the stocks and updates a row in place on a tick', (
    tester,
  ) async {
    await tester.pumpWidget(const TradingApp());
    await tester.pump();

    expect(find.byType(ExplorePage), findsOneWidget);
    expect(inRow('RELIANCE', 'RELIANCE'), findsOneWidget);
    expect(inRow('RELIANCE', '2,945.35'), findsOneWidget);

    feed.push('RELIANCE', 295000);
    // flush timer → bloc event → emit → rebuild
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));

    expect(inRow('RELIANCE', '2,950.00'), findsOneWidget);
    expect(inRow('RELIANCE', '2,945.35'), findsNothing);
    expect(inRow('RELIANCE', '+4.65'), findsOneWidget);
    expect(inRow('RELIANCE', '▲ +0.16%'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1)); // let the flash finish
  });

  testWidgets('top movers keep their places as the ranking changes', (
    tester,
  ) async {
    await tester.pumpWidget(const TradingApp());
    await tester.pump();

    Future<void> tick(String symbol, int paise) async {
      feed.push(symbol, paise);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 1));
    }

    Offset at(String symbol) =>
        tester.getTopLeft(find.byKey(ValueKey('mover-$symbol')));

    // RELIANCE goes up first, so it takes the first slot.
    await tick('RELIANCE', 297480); // +1%
    await tick('TCS', 388830); // +2%, ranks above RELIANCE
    final reliance = at('RELIANCE');
    final tcs = at('TCS');
    expect(reliance.dx, lessThan(tcs.dx));

    // The ranking flips back and forth; the cards stay where they are.
    await tick('RELIANCE', 303370); // +3%
    await tick('TCS', 396460); // +4%
    expect(at('RELIANCE'), reliance);
    expect(at('TCS'), tcs);

    await tester.pump(const Duration(seconds: 1)); // let the flash finish
  });
}
