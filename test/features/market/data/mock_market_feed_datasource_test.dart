import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/market/data/datasources/mock_market_feed_datasource.dart';
import 'package:trading_app/features/market/data/models/price_tick_model.dart';

void main() {
  const opening = {'AAA': 100000, 'BBB': 50000};

  MockMarketFeedDataSource feed({double rate = 2}) => MockMarketFeedDataSource(
    ticksPerSecondPerStock: rate,
    random: Random(42),
  );

  test('emits ticks at the configured average rate', () {
    fakeAsync((async) {
      final source = feed(rate: 5);
      final ticks = <PriceTickModel>[];
      source.ticks.listen(ticks.add);
      source.start(opening);

      async.elapse(const Duration(seconds: 10));
      // 5 ticks/s × 2 stocks × 10 s = 100 (±1 for the fractional carry)
      expect(ticks.length, inInclusiveRange(99, 100));
      source.dispose();
    });
  });

  test('changing the rate takes effect immediately', () {
    fakeAsync((async) {
      final source = feed(rate: 1);
      var count = 0;
      source.ticks.listen((_) => count++);
      source.start(opening);
      async.elapse(const Duration(seconds: 1));
      final atSlowRate = count;

      source.ticksPerSecondPerStock = 20;
      async.elapse(const Duration(seconds: 1));
      expect(atSlowRate, inInclusiveRange(1, 2));
      expect(count - atSlowRate, inInclusiveRange(39, 41));
      source.dispose();
    });
  });

  test('prices stay on the ₹0.05 grid, move every tick and stay in bounds', () {
    fakeAsync((async) {
      final source = feed(rate: 20);
      final last = Map.of(opening);
      source.ticks.listen((tick) {
        expect(tick.pricePaise % MockMarketFeedDataSource.tickSizePaise, 0);
        expect(tick.pricePaise, isNot(last[tick.symbol]));
        final anchor = opening[tick.symbol]!;
        expect(tick.pricePaise, inInclusiveRange(anchor * 0.8, anchor * 1.2));
        last[tick.symbol] = tick.pricePaise;
      });
      source.start(opening);
      async.elapse(const Duration(seconds: 30));
      source.dispose();
    });
  });

  test('sequence numbers strictly increase', () {
    fakeAsync((async) {
      final source = feed(rate: 10);
      var previous = 0;
      source.ticks.listen((tick) {
        expect(tick.sequence, greaterThan(previous));
        previous = tick.sequence;
      });
      source.start(opening);
      async.elapse(const Duration(seconds: 2));
      source.dispose();
    });
  });

  test('pause stops ticks and resume restarts them', () {
    fakeAsync((async) {
      final source = feed(rate: 5);
      var count = 0;
      source.ticks.listen((_) => count++);
      source.start(opening);
      async.elapse(const Duration(seconds: 1));

      source.pause();
      expect(source.isPaused, isTrue);
      final whilePaused = count;
      async.elapse(const Duration(seconds: 5));
      expect(count, whilePaused);

      source.resume();
      async.elapse(const Duration(seconds: 1));
      expect(count, greaterThan(whilePaused));
      source.dispose();
    });
  });

  test('rejects a non-positive rate', () {
    expect(() => feed().ticksPerSecondPerStock = 0, throwsArgumentError);
  });
}
