part of 'holdings_bloc.dart';

final class HoldingsState extends Equatable {
  const HoldingsState({
    required this.sort,
    required this.view,
    required this.order,
  });

  static const initial = HoldingsState(
    sort: HoldingsSort.initial,
    view: HoldingsView.empty,
    order: [],
  );

  final HoldingsSort sort;

  /// Every holding valued at the latest prices, and the totals.
  final HoldingsView view;

  /// Symbols in the order shown on screen (a snapshot; see [isOrderStale]).
  final List<String> order;

  HoldingValuation? rowOf(String symbol) => view.rows[symbol];

  bool get isEmpty => view.rows.isEmpty;

  /// True when live prices would sort the list differently from what is
  /// shown. Only price-based sorts can go stale.
  bool get isOrderStale =>
      sort.field.isLive &&
      !const ListEquality<String>().equals(order, view.sortedSymbols);

  HoldingsState copyWith({
    HoldingsSort? sort,
    HoldingsView? view,
    List<String>? order,
  }) => HoldingsState(
    sort: sort ?? this.sort,
    view: view ?? this.view,
    order: order ?? this.order,
  );

  @override
  List<Object?> get props => [sort, view, order];
}
