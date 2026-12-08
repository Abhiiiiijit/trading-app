import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/scheduling/flush_scheduler.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../market/domain/entities/quote.dart';
import '../../../market/domain/usecases/market_usecases.dart';
import '../../../portfolio/domain/entities/holding.dart';
import '../../../portfolio/domain/entities/portfolio.dart';
import '../../../portfolio/domain/usecases/portfolio_usecases.dart';
import '../../domain/entities/holding_valuation.dart';
import '../../domain/entities/holdings_sort.dart';
import '../../domain/entities/holdings_view.dart';
import '../../domain/usecases/holdings_usecases.dart';

part 'holdings_event.dart';
part 'holdings_state.dart';

/// Live holdings: every position valued at the latest price, plus totals.
///
/// * Ticks for stocks you don't hold are ignored before any work is done.
/// * Ticks for held stocks are buffered and valued **once per frame**, like
///   [MarketBloc], so a burst of ticks costs one recalculation.
/// * Each row selects its own [HoldingValuation], so a tick rebuilds only the
///   row whose price moved, plus the summary.
/// * The display order is a snapshot: it is recomputed when the sort or the
///   holdings change, or on request, but not on every tick, so rows never
///   jump under the user's finger. [HoldingsState.isOrderStale] says when live
///   prices would put them in a different order.
class HoldingsBloc extends Bloc<HoldingsEvent, HoldingsState> {
  factory HoldingsBloc({
    required GetPortfolio getPortfolio,
    required WatchPortfolio watchPortfolio,
    required GetLatestQuotes getLatestQuotes,
    required WatchQuotes watchQuotes,
    required GetHoldingsSort getSort,
    required BuildHoldingsView buildView,
    required SaveHoldingsSort saveSort,
    required FlushScheduler flushScheduler,
  }) {
    final holdings = getPortfolio(noParams).valueOrNull?.holdings ?? const {};
    final quotes = {...?getLatestQuotes(noParams).valueOrNull};
    final sort = getSort(noParams).valueOrNull ?? HoldingsSort.initial;
    final view = buildView(
      BuildHoldingsViewParams(holdings: holdings, quotes: quotes, sort: sort),
    ).valueOrNull!;
    return HoldingsBloc._(
      initial: HoldingsState(sort: sort, view: view, order: view.sortedSymbols),
      holdings: holdings,
      quotes: quotes,
      watchPortfolio: watchPortfolio,
      watchQuotes: watchQuotes,
      buildView: buildView,
      saveSort: saveSort,
      flushScheduler: flushScheduler,
    );
  }

  HoldingsBloc._({
    required HoldingsState initial,
    required this._holdings,
    required this._quotes,
    required WatchPortfolio watchPortfolio,
    required WatchQuotes watchQuotes,
    required this._buildView,
    required this._saveSort,
    required this._flushScheduler,
  }) : super(initial) {
    on<_HoldingsPortfolioChanged>(_onPortfolioChanged);
    on<_HoldingsQuotesFlushed>(_onQuotesFlushed);
    on<HoldingsSortChanged>(_onSortChanged);
    on<HoldingsResortRequested>(_onResortRequested);
    _subscriptions = [
      watchPortfolio(noParams)
          .listen((portfolio) => add(_HoldingsPortfolioChanged(portfolio))),
      watchQuotes(noParams).listen(_buffer),
    ];
  }

  final BuildHoldingsView _buildView;
  final SaveHoldingsSort _saveSort;
  final FlushScheduler _flushScheduler;

  late final List<StreamSubscription<Object>> _subscriptions;
  Map<String, Holding> _holdings;
  final Map<String, Quote> _quotes;

  final Map<String, Quote> _pending = {};
  bool _flushScheduled = false;

  void _buffer(Quote quote) {
    if (!_holdings.containsKey(quote.symbol)) return; // not held: no work
    _pending[quote.symbol] = quote;
    if (_flushScheduled) return;
    _flushScheduled = true;
    _flushScheduler.schedule(_flush);
  }

  void _flush() {
    _flushScheduled = false;
    if (isClosed || _pending.isEmpty) return;
    final batch = Map.of(_pending);
    _pending.clear();
    add(_HoldingsQuotesFlushed(batch));
  }

  HoldingsView _view(HoldingsSort sort) => _buildView(
    BuildHoldingsViewParams(holdings: _holdings, quotes: _quotes, sort: sort),
  ).valueOrNull!;

  void _onPortfolioChanged(
    _HoldingsPortfolioChanged event,
    Emitter<HoldingsState> emit,
  ) {
    final holdings = event.portfolio.holdings;
    if (const MapEquality<String, Holding>().equals(holdings, _holdings)) {
      return; // only the cash balance changed
    }
    _holdings = holdings;
    final view = _view(state.sort);
    // A position was opened, closed or resized: re-sort so it lands in place.
    emit(state.copyWith(view: view, order: view.sortedSymbols));
  }

  void _onQuotesFlushed(
    _HoldingsQuotesFlushed event,
    Emitter<HoldingsState> emit,
  ) {
    _quotes.addAll(event.quotes);
    emit(state.copyWith(view: _view(state.sort)));
  }

  void _onSortChanged(HoldingsSortChanged event, Emitter<HoldingsState> emit) {
    final sort = _saveSort(event.sort).valueOrNull ?? event.sort;
    final view = _view(sort);
    emit(state.copyWith(sort: sort, view: view, order: view.sortedSymbols));
  }

  void _onResortRequested(
    HoldingsResortRequested event,
    Emitter<HoldingsState> emit,
  ) {
    emit(state.copyWith(order: state.view.sortedSymbols));
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
