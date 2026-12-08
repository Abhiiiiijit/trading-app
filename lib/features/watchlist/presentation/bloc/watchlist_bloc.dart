import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/presentation/ui_message.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/watchlist.dart';
import '../../domain/usecases/watchlist_usecases.dart';

part 'watchlist_event.dart';
part 'watchlist_state.dart';

/// Feature 1: the user's watchlists and which one is selected.
///
/// All use cases are synchronous (persistence happens in the background), so
/// every event is applied within the same frame. This matters for drag-to-
/// reorder and swipe-to-dismiss, which require the list to change immediately.
class WatchlistBloc extends Bloc<WatchlistEvent, WatchlistState> {
  WatchlistBloc({
    required GetWatchlists getWatchlists,
    required WatchWatchlistFailures watchFailures,
    required this._validateName,
    required this._create,
    required this._rename,
    required this._delete,
    required this._addStock,
    required this._removeStock,
    required this._reorder,
    required this._reset,
  }) : super(_initialState(getWatchlists)) {
    on<WatchlistSelected>(_onSelected);
    on<WatchlistCreated>(_onCreated);
    on<WatchlistRenamed>(_onRenamed);
    on<WatchlistDeleted>(_onDeleted);
    on<WatchlistStockAdded>(_onStockAdded);
    on<WatchlistStockRemoved>(_onStockRemoved);
    on<WatchlistStocksReordered>(_onStocksReordered);
    on<WatchlistsResetRequested>(_onResetRequested);
    on<_WatchlistFailureReported>(_onFailureReported);
    _failures = watchFailures(noParams)
        .listen((failure) => add(_WatchlistFailureReported(failure)));
  }

  final ValidateWatchlistName _validateName;
  final CreateWatchlist _create;
  final RenameWatchlist _rename;
  final DeleteWatchlist _delete;
  final AddStockToWatchlist _addStock;
  final RemoveStockFromWatchlist _removeStock;
  final ReorderWatchlistStocks _reorder;
  final ResetWatchlists _reset;
  late final StreamSubscription<Failure> _failures;
  int _messageId = 0;

  static WatchlistState _initialState(GetWatchlists getWatchlists) {
    final watchlists = getWatchlists(noParams).valueOrNull ?? const [];
    return WatchlistState(
      watchlists: watchlists,
      selectedId: watchlists.isEmpty ? null : watchlists.first.id,
    );
  }

  /// Inline validation for the name dialog. Returns an error or `null`.
  String? validateName(String name, {String? excludingId}) =>
      _validateName(ValidateWatchlistNameParams(name, excludingId: excludingId))
          .failureOrNull
          ?.message;

  void _onSelected(WatchlistSelected event, Emitter<WatchlistState> emit) {
    if (state.watchlists.any((w) => w.id == event.watchlistId)) {
      emit(state.copyWith(selectedId: () => event.watchlistId));
    }
  }

  void _onCreated(WatchlistCreated event, Emitter<WatchlistState> emit) {
    switch (_create(event.name)) {
      case Success(value: final created):
        emit(
          state.copyWith(
            watchlists: [...state.watchlists, created],
            selectedId: () => created.id,
          ),
        );
      case Err(:final failure):
        _report(failure, emit);
    }
  }

  void _onRenamed(WatchlistRenamed event, Emitter<WatchlistState> emit) {
    _applyList(
      _rename(
        RenameWatchlistParams(watchlistId: event.watchlistId, name: event.name),
      ),
      emit,
    );
  }

  void _onDeleted(WatchlistDeleted event, Emitter<WatchlistState> emit) {
    final index = state.watchlists.indexWhere((w) => w.id == event.watchlistId);
    switch (_delete(event.watchlistId)) {
      case Success(value: final remaining):
        String? selected = state.selectedId;
        if (selected == event.watchlistId) {
          // Select the neighbour that slid into the deleted one's place.
          selected = remaining.isEmpty
              ? null
              : remaining[index.clamp(0, remaining.length - 1)].id;
        }
        emit(state.copyWith(watchlists: remaining, selectedId: () => selected));
      case Err(:final failure):
        _report(failure, emit);
    }
  }

  void _onStockAdded(WatchlistStockAdded event, Emitter<WatchlistState> emit) {
    _applyList(
      _addStock(
        AddStockParams(
          watchlistId: event.watchlistId,
          symbol: event.symbol,
          index: event.index,
        ),
      ),
      emit,
    );
  }

  void _onStockRemoved(
    WatchlistStockRemoved event,
    Emitter<WatchlistState> emit,
  ) {
    _applyList(
      _removeStock(
        RemoveStockParams(watchlistId: event.watchlistId, symbol: event.symbol),
      ),
      emit,
    );
  }

  void _onStocksReordered(
    WatchlistStocksReordered event,
    Emitter<WatchlistState> emit,
  ) {
    _applyList(
      _reorder(
        ReorderStocksParams(
          watchlistId: event.watchlistId,
          from: event.from,
          to: event.to,
        ),
      ),
      emit,
    );
  }

  void _onResetRequested(
    WatchlistsResetRequested event,
    Emitter<WatchlistState> emit,
  ) {
    final watchlists = _reset(noParams).valueOrNull ?? const [];
    emit(
      state.copyWith(
        watchlists: watchlists,
        selectedId: () => watchlists.isEmpty ? null : watchlists.first.id,
      ),
    );
  }

  void _onFailureReported(
    _WatchlistFailureReported event,
    Emitter<WatchlistState> emit,
  ) => _report(event.failure, emit);

  void _applyList(
    Result<List<Watchlist>> result,
    Emitter<WatchlistState> emit,
  ) {
    switch (result) {
      case Success(value: final watchlists):
        emit(state.copyWith(watchlists: watchlists));
      case Err(:final failure):
        _report(failure, emit);
    }
  }

  void _report(Failure failure, Emitter<WatchlistState> emit) =>
      emit(state.copyWith(message: UiMessage(++_messageId, failure.message)));

  @override
  Future<void> close() async {
    await _failures.cancel();
    return super.close();
  }
}
