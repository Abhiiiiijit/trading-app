import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/di/injection_container.dart';
import 'package:trading_app/core/scheduling/flush_scheduler.dart';
import 'package:trading_app/core/storage/key_value_store.dart';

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

  testWidgets('shows the stocks and updates a row in place on a tick', (
    tester,
  ) async {
    await tester.pumpWidget(const TradingApp());
    await tester.pump();

    expect(find.widgetWithText(AppBar, 'Markets'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('2,945.35'), findsOneWidget);

    feed.push('RELIANCE', 295000);
    // flush timer → bloc event → emit → rebuild
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));

    expect(find.text('2,950.00'), findsOneWidget);
    expect(find.text('2,945.35'), findsNothing);
    expect(find.text('+4.65'), findsOneWidget);
    expect(find.text('▲ +0.16%'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1)); // let the flash finish
  });
}
