import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/percent.dart';
import 'package:trading_app/features/holdings/domain/entities/holding_valuation.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_summary.dart';
import 'package:trading_app/features/holdings/domain/usecases/holdings_usecases.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/portfolio/domain/entities/holding.dart';

Money rs(String value) => Money.parse(value);

Holding holding(String symbol, int qty, String invested) =>
    Holding(symbol: symbol, quantity: qty, investedAmount: rs(invested));

Quote quote(String symbol, String ltp, String previousClose) => Quote(
  symbol: symbol,
  lastPrice: rs(ltp),
  previousClose: rs(previousClose),
  direction: TickDirection.unchanged,
  sequence: 1,
);

void main() {
  group('HoldingValuation', () {
    test('values a holding at the live price, exactly', () {
      // 3 shares bought for ₹1,000.00 in total → average ₹333.33.
      final row = HoldingValuation(
        holding: holding('ITC', 3, '1000.00'),
        quote: quote('ITC', '340.05', '330.00'),
      );
      expect(row.averagePrice, rs('333.33'));
      expect(row.currentValue, rs('1020.15'));
      expect(row.pnl, rs('20.15'));
      expect(row.pnlPercent, const Percent.fromBasisPoints(202)); // 2.015 %
      expect(row.dayPnl, rs('30.15')); // (340.05 − 330.00) × 3
      expect(row.dayChangePercent, const Percent.fromBasisPoints(305));
    });

    test('a loss is negative', () {
      final row = HoldingValuation(
        holding: holding('SBIN', 10, '8100.00'),
        quote: quote('SBIN', '805.50', '810.00'),
      );
      expect(row.pnl, rs('-45.00'));
      expect(row.pnlPercent!.sign, -1);
    });

    test('without a price the live figures are null, not zero', () {
      final row = HoldingValuation(
        holding: holding('LT', 1, '3500.00'),
        quote: null,
      );
      expect(row.isPriced, isFalse);
      expect(row.currentValue, isNull);
      expect(row.pnl, isNull);
      expect(row.dayPnl, isNull);
    });
  });

  group('HoldingsSummary', () {
    test('totals equal the rows added up', () {
      final rows = [
        HoldingValuation(
          holding: holding('ITC', 3, '1000.00'),
          quote: quote('ITC', '340.05', '330.00'),
        ),
        HoldingValuation(
          holding: holding('SBIN', 10, '8100.00'),
          quote: quote('SBIN', '805.50', '810.00'),
        ),
      ];
      final summary = HoldingsSummary.of(rows);
      expect(summary.invested, rs('9100.00'));
      expect(summary.currentValue, rs('9075.15'));
      expect(summary.pnl, rs('-24.85'));
      expect(summary.pnl, rows[0].pnl! + rows[1].pnl!);
      expect(summary.dayPnl, rs('-14.85')); // 30.15 − 45.00
      expect(summary.pnlPercent, const Percent.fromBasisPoints(-27));
      expect(summary.holdingsCount, 2);
    });

    test('an unpriced holding counts at cost and is flagged', () {
      final summary = HoldingsSummary.of([
        HoldingValuation(holding: holding('LT', 1, '3500.00'), quote: null),
      ]);
      expect(summary.currentValue, rs('3500.00'));
      expect(summary.pnl, Money.zero);
      expect(summary.unpricedCount, 1);
    });

    test('empty portfolio has zero totals and 0 %', () {
      final summary = HoldingsSummary.of(const []);
      expect(summary.isEmpty, isTrue);
      expect(summary.pnlPercent, Percent.zero);
      expect(summary.dayPnlPercent, Percent.zero);
    });
  });

  group('HoldingsSort', () {
    final rows = [
      HoldingValuation(
        holding: holding('TCS', 1, '3800.00'),
        quote: quote('TCS', '3900.00', '3800.00'), // P&L +100, value 3900
      ),
      HoldingValuation(
        holding: holding('ITC', 10, '4000.00'),
        quote: quote('ITC', '420.00', '430.00'), // P&L +200, value 4200
      ),
      HoldingValuation(
        holding: holding('AXISBANK', 2, '2400.00'),
        quote: quote('AXISBANK', '1150.00', '1160.00'), // P&L −100
      ),
      HoldingValuation(holding: holding('LT', 1, '3500.00'), quote: null),
    ];
    List<String> order(HoldingsSort sort) =>
        sort.apply(rows).map((r) => r.symbol).toList();

    test('defaults to symbol A→Z', () {
      expect(order(HoldingsSort.initial), ['AXISBANK', 'ITC', 'LT', 'TCS']);
    });

    test('P&L biggest first, unpriced last', () {
      final sort = HoldingsSort.by(HoldingsSortField.pnl);
      expect(sort.descending, isTrue);
      expect(order(sort), ['ITC', 'TCS', 'AXISBANK', 'LT']);
    });

    test('reversing keeps unpriced rows last', () {
      final sort = HoldingsSort.by(HoldingsSortField.pnl).reversed();
      expect(order(sort), ['AXISBANK', 'TCS', 'ITC', 'LT']);
    });

    test('current value and day change', () {
      expect(order(HoldingsSort.by(HoldingsSortField.currentValue)), [
        'ITC',
        'TCS',
        'AXISBANK',
        'LT',
      ]);
      expect(order(HoldingsSort.by(HoldingsSortField.dayChange)), [
        'TCS', // +2.63 %
        'AXISBANK', // −0.86 %
        'ITC', // −2.33 %
        'LT',
      ]);
    });

    test('ties are broken by symbol', () {
      final tied = [
        HoldingValuation(
          holding: holding('TCS', 1, '100.00'),
          quote: quote('TCS', '110.00', '100.00'),
        ),
        HoldingValuation(
          holding: holding('INFY', 1, '100.00'),
          quote: quote('INFY', '110.00', '100.00'),
        ),
      ];
      final sorted = HoldingsSort.by(HoldingsSortField.pnl).apply(tied);
      expect(sorted.map((r) => r.symbol), ['INFY', 'TCS']);
    });
  });

  test('BuildHoldingsView values, sorts and totals in one pass', () {
    final view = const BuildHoldingsView()(
      BuildHoldingsViewParams(
        holdings: {
          'TCS': holding('TCS', 1, '3800.00'),
          'ITC': holding('ITC', 10, '4000.00'),
        },
        quotes: {
          'TCS': quote('TCS', '3900.00', '3800.00'),
          'ITC': quote('ITC', '420.00', '430.00'),
        },
        sort: HoldingsSort.by(HoldingsSortField.pnl),
      ),
    ).valueOrNull!;
    expect(view.sortedSymbols, ['ITC', 'TCS']);
    expect(view.rows['TCS']!.pnl, rs('100.00'));
    expect(view.summary.currentValue, rs('8100.00'));
    expect(view.summary.pnl, rs('300.00'));
  });
}
