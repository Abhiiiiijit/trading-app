import 'package:equatable/equatable.dart';

import 'holding_valuation.dart';
import 'holdings_summary.dart';

/// Everything the holdings screen shows, valued at one set of prices.
final class HoldingsView extends Equatable {
  const HoldingsView({
    required this.rows,
    required this.sortedSymbols,
    required this.summary,
  });

  static const empty = HoldingsView(
    rows: {},
    sortedSymbols: [],
    summary: HoldingsSummary.empty,
  );

  /// Valuation per symbol.
  final Map<String, HoldingValuation> rows;

  /// Symbols in the requested sort order at these prices.
  final List<String> sortedSymbols;
  final HoldingsSummary summary;

  @override
  List<Object?> get props => [rows, sortedSymbols, summary];
}
