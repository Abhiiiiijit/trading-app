import 'package:equatable/equatable.dart';

import '../../../../core/money/money.dart';
import '../../../../core/money/percent.dart';
import 'holding_valuation.dart';

/// Totals across all holdings.
///
/// Totals are sums of the exact per-row figures, so the summary always equals
/// the rows added up. A holding without a price is counted at cost (no P&L)
/// and reported in [unpricedCount], so the totals never silently drop it.
final class HoldingsSummary extends Equatable {
  const HoldingsSummary({
    required this.invested,
    required this.currentValue,
    required this.dayPnl,
    required this.holdingsCount,
    required this.unpricedCount,
  });

  factory HoldingsSummary.of(Iterable<HoldingValuation> rows) {
    var invested = Money.zero;
    var current = Money.zero;
    var day = Money.zero;
    var count = 0;
    var unpriced = 0;
    for (final row in rows) {
      count++;
      invested += row.invested;
      current += row.currentValue ?? row.invested;
      day += row.dayPnl ?? Money.zero;
      if (!row.isPriced) unpriced++;
    }
    return HoldingsSummary(
      invested: invested,
      currentValue: current,
      dayPnl: day,
      holdingsCount: count,
      unpricedCount: unpriced,
    );
  }

  static const empty = HoldingsSummary(
    invested: Money.zero,
    currentValue: Money.zero,
    dayPnl: Money.zero,
    holdingsCount: 0,
    unpricedCount: 0,
  );

  final Money invested;
  final Money currentValue;

  /// Today's move across all positions, against previous close.
  final Money dayPnl;
  final int holdingsCount;
  final int unpricedCount;

  Money get pnl => currentValue - invested;
  Percent get pnlPercent => Percent.ratio(pnl, invested);

  /// Day's P&L as a share of yesterday's value (current value − day's move).
  Percent get dayPnlPercent => Percent.ratio(dayPnl, currentValue - dayPnl);

  bool get isEmpty => holdingsCount == 0;

  @override
  List<Object?> get props => [
    invested,
    currentValue,
    dayPnl,
    holdingsCount,
    unpricedCount,
  ];
}
