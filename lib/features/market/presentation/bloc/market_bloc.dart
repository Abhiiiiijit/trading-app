import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/scheduling/flush_scheduler.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/quote.dart';
import '../../domain/entities/stock.dart';
import '../../domain/usecases/market_usecases.dart';

part 'market_event.dart';
part 'market_state.dart';

/// App-wide live prices.
///
/// Ticks can arrive far faster than the screen refreshes (50–200/s under
/// stress). Instead of emitting per tick, the bloc keeps only the newest quote
/// per symbol in a buffer and flushes it once per frame via [FlushScheduler].
/// The UI therefore never does more work than it can draw, and widgets that
/// select a single symbol rebuild only when that symbol actually changed.
class MarketBloc extends Bloc<MarketEvent, MarketState> {
  MarketBloc({
    required GetStockUniverse getStockUniverse,
    required GetLatestQuotes getLatestQuotes,
    required this._watchQuotes,
    required this._flushScheduler,
  }) : super(
         MarketState(
           stocks: getStockUniverse(noParams).valueOrNull ?? const [],
           quotes: getLatestQuotes(noParams).valueOrNull ?? const {},
         ),
       ) {
    on<MarketSubscriptionRequested>(_onSubscriptionRequested);
    on<_MarketQuotesFlushed>(_onQuotesFlushed);
  }

  final WatchQuotes _watchQuotes;
  final FlushScheduler _flushScheduler;

  StreamSubscription<Quote>? _subscription;
  final Map<String, Quote> _pending = {};
  bool _flushScheduled = false;

  final Stopwatch _rateWindow = Stopwatch();
  int _ticksInWindow = 0;

  void _onSubscriptionRequested(
    MarketSubscriptionRequested event,
    Emitter<MarketState> emit,
  ) {
    _subscription ??= _watchQuotes(noParams).listen(_buffer);
    _rateWindow.start();
  }

  void _buffer(Quote quote) {
    _pending[quote.symbol] = quote; // newer tick replaces an unflushed one
    _ticksInWindow++;
    if (_flushScheduled) return;
    _flushScheduled = true;
    _flushScheduler.schedule(_flush);
  }

  void _flush() {
    _flushScheduled = false;
    if (isClosed || _pending.isEmpty) return;
    final batch = Map.of(_pending);
    _pending.clear();
    add(_MarketQuotesFlushed(batch));
  }

  void _onQuotesFlushed(_MarketQuotesFlushed event, Emitter<MarketState> emit) {
    var measured = state.measuredTicksPerSecond;
    final elapsedMs = _rateWindow.elapsedMilliseconds;
    if (elapsedMs >= 1000) {
      measured = (_ticksInWindow * 1000 / elapsedMs).round();
      _ticksInWindow = 0;
      _rateWindow.reset();
    }
    emit(
      state.copyWith(
        quotes: Map.unmodifiable({...state.quotes, ...event.quotes}),
        measuredTicksPerSecond: measured,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
