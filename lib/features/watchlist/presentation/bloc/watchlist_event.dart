part of 'watchlist_bloc.dart';

sealed class WatchlistEvent extends Equatable {
  const WatchlistEvent();

  @override
  List<Object?> get props => [];
}

final class WatchlistSelected extends WatchlistEvent {
  const WatchlistSelected(this.watchlistId);
  final String watchlistId;

  @override
  List<Object?> get props => [watchlistId];
}

final class WatchlistCreated extends WatchlistEvent {
  const WatchlistCreated(this.name);
  final String name;

  @override
  List<Object?> get props => [name];
}

final class WatchlistRenamed extends WatchlistEvent {
  const WatchlistRenamed({required this.watchlistId, required this.name});
  final String watchlistId;
  final String name;

  @override
  List<Object?> get props => [watchlistId, name];
}

final class WatchlistDeleted extends WatchlistEvent {
  const WatchlistDeleted(this.watchlistId);
  final String watchlistId;

  @override
  List<Object?> get props => [watchlistId];
}

final class WatchlistStockAdded extends WatchlistEvent {
  const WatchlistStockAdded({
    required this.watchlistId,
    required this.symbol,
    this.index,
  });
  final String watchlistId;
  final String symbol;
  final int? index;

  @override
  List<Object?> get props => [watchlistId, symbol, index];
}

final class WatchlistStockRemoved extends WatchlistEvent {
  const WatchlistStockRemoved({
    required this.watchlistId,
    required this.symbol,
  });
  final String watchlistId;
  final String symbol;

  @override
  List<Object?> get props => [watchlistId, symbol];
}

/// [to] is the index the stock should end up at.
final class WatchlistStocksReordered extends WatchlistEvent {
  const WatchlistStocksReordered({
    required this.watchlistId,
    required this.from,
    required this.to,
  });
  final String watchlistId;
  final int from;
  final int to;

  @override
  List<Object?> get props => [watchlistId, from, to];
}

final class WatchlistsResetRequested extends WatchlistEvent {
  const WatchlistsResetRequested();
}

final class _WatchlistFailureReported extends WatchlistEvent {
  const _WatchlistFailureReported(this.failure);
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
