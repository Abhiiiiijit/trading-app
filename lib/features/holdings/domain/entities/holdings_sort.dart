import 'package:equatable/equatable.dart';

import 'holding_valuation.dart';

/// What the holdings list can be sorted by.
enum HoldingsSortField {
  symbol('Symbol'),
  currentValue('Current value'),
  invested('Invested'),
  pnl('P&L'),
  pnlPercent('P&L %'),
  dayChange("Day's change %");

  const HoldingsSortField(this.label);

  final String label;

  /// Whether the order depends on live prices (and can go stale on a tick).
  bool get isLive => switch (this) {
    symbol || invested => false,
    currentValue || pnl || pnlPercent || dayChange => true,
  };

  /// Natural direction when the field is first picked: A→Z for the symbol,
  /// biggest first for amounts.
  bool get defaultDescending => this != symbol;
}

/// A sort field plus direction.
final class HoldingsSort extends Equatable {
  const HoldingsSort(this.field, {required this.descending});

  factory HoldingsSort.by(HoldingsSortField field) =>
      HoldingsSort(field, descending: field.defaultDescending);

  static const initial = HoldingsSort(
    HoldingsSortField.symbol,
    descending: false,
  );

  final HoldingsSortField field;
  final bool descending;

  HoldingsSort reversed() => HoldingsSort(field, descending: !descending);

  /// Returns [rows] sorted by this order.
  ///
  /// Rows without a price always go last, whatever the direction. Ties are
  /// broken by symbol (A→Z) so the order is stable and deterministic.
  List<HoldingValuation> apply(Iterable<HoldingValuation> rows) =>
      rows.toList()..sort(compare);

  int compare(HoldingValuation a, HoldingValuation b) {
    final byField = switch (field) {
      HoldingsSortField.symbol => _by(a.symbol, b.symbol),
      HoldingsSortField.currentValue => _by(a.currentValue, b.currentValue),
      HoldingsSortField.invested => _by(a.invested, b.invested),
      HoldingsSortField.pnl => _by(a.pnl, b.pnl),
      HoldingsSortField.pnlPercent => _by(a.pnlPercent, b.pnlPercent),
      HoldingsSortField.dayChange => _by(
        a.dayChangePercent,
        b.dayChangePercent,
      ),
    };
    return byField != 0 ? byField : a.symbol.compareTo(b.symbol);
  }

  /// Compares in this direction, with `null` (no price) always last.
  int _by<T extends Comparable<T>>(T? x, T? y) {
    if (x == null || y == null) {
      if (x == null && y == null) return 0;
      return x == null ? 1 : -1;
    }
    final result = x.compareTo(y);
    return descending ? -result : result;
  }

  @override
  List<Object?> get props => [field, descending];
}
