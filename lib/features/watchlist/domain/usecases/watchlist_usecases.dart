import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../market/domain/repositories/market_repository.dart';
import '../entities/watchlist.dart';
import '../repositories/watchlist_repository.dart';
import '../watchlist_rules.dart';

/// Shared helpers for use cases that change one watchlist.
mixin _EditsWatchlist {
  WatchlistRepository get repository;

  Result<List<Watchlist>> edit(
    String watchlistId,
    Result<Watchlist> Function(Watchlist current) change,
  ) {
    final all = repository.watchlists;
    final index = all.indexWhere((w) => w.id == watchlistId);
    if (index < 0) return const Err(WatchlistNotFoundFailure());
    switch (change(all[index])) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final value):
        if (value == all[index]) return Success(all); // nothing changed
        final next = [...all]..[index] = value;
        repository.save(next);
        return Success(repository.watchlists);
    }
  }
}

final class GetWatchlists implements SyncUseCase<List<Watchlist>, NoParams> {
  const GetWatchlists(this._repository);
  final WatchlistRepository _repository;

  @override
  Result<List<Watchlist>> call(NoParams params) =>
      Success(_repository.watchlists);
}

final class WatchWatchlistFailures implements StreamUseCase<Failure, NoParams> {
  const WatchWatchlistFailures(this._repository);
  final WatchlistRepository _repository;

  @override
  Stream<Failure> call(NoParams params) => _repository.failures;
}

final class ValidateWatchlistNameParams extends Equatable {
  const ValidateWatchlistNameParams(this.name, {this.excludingId});
  final String name;
  final String? excludingId;

  @override
  List<Object?> get props => [name, excludingId];
}

final class ValidateWatchlistName
    implements SyncUseCase<String, ValidateWatchlistNameParams> {
  const ValidateWatchlistName(this._repository);
  final WatchlistRepository _repository;

  @override
  Result<String> call(ValidateWatchlistNameParams params) =>
      WatchlistRules.validateName(
        params.name,
        _repository.watchlists,
        excludingId: params.excludingId,
      );
}

/// Creates an empty watchlist and returns it.
final class CreateWatchlist implements SyncUseCase<Watchlist, String> {
  const CreateWatchlist(this._repository, this._ids);
  final WatchlistRepository _repository;
  final IdGenerator _ids;

  @override
  Result<Watchlist> call(String name) {
    final all = _repository.watchlists;
    if (all.length >= WatchlistRules.maxWatchlists) {
      return const Err(
        WatchlistLimitFailure(
          'You can have at most ${WatchlistRules.maxWatchlists} watchlists',
        ),
      );
    }
    switch (WatchlistRules.validateName(name, all)) {
      case Err(:final failure):
        return Err(failure);
      case Success(value: final validName):
        final created = Watchlist(id: _ids.next('WL'), name: validName);
        _repository.save([...all, created]);
        return Success(created);
    }
  }
}

final class RenameWatchlistParams extends Equatable {
  const RenameWatchlistParams({required this.watchlistId, required this.name});
  final String watchlistId;
  final String name;

  @override
  List<Object?> get props => [watchlistId, name];
}

final class RenameWatchlist
    with _EditsWatchlist
    implements SyncUseCase<List<Watchlist>, RenameWatchlistParams> {
  const RenameWatchlist(this.repository);
  @override
  final WatchlistRepository repository;

  @override
  Result<List<Watchlist>> call(RenameWatchlistParams params) => edit(
    params.watchlistId,
    (current) => switch (WatchlistRules.validateName(
      params.name,
      repository.watchlists,
      excludingId: current.id,
    )) {
      Success(:final value) => Success(current.renamed(value)),
      Err(:final failure) => Err(failure),
    },
  );
}

final class DeleteWatchlist implements SyncUseCase<List<Watchlist>, String> {
  const DeleteWatchlist(this._repository);
  final WatchlistRepository _repository;

  @override
  Result<List<Watchlist>> call(String watchlistId) {
    final all = _repository.watchlists;
    if (!all.any((w) => w.id == watchlistId)) {
      return const Err(WatchlistNotFoundFailure());
    }
    _repository.save([
      for (final w in all)
        if (w.id != watchlistId) w,
    ]);
    return Success(_repository.watchlists);
  }
}

final class AddStockParams extends Equatable {
  const AddStockParams({
    required this.watchlistId,
    required this.symbol,
    this.index,
  });
  final String watchlistId;
  final String symbol;

  /// Position to insert at (e.g. when undoing a removal); end if null.
  final int? index;

  @override
  List<Object?> get props => [watchlistId, symbol, index];
}

final class AddStockToWatchlist
    with _EditsWatchlist
    implements SyncUseCase<List<Watchlist>, AddStockParams> {
  const AddStockToWatchlist(this.repository, this._market);
  @override
  final WatchlistRepository repository;
  final MarketRepository _market;

  @override
  Result<List<Watchlist>> call(AddStockParams params) {
    if (!_market.stocks.any((s) => s.symbol == params.symbol)) {
      return Err(UnknownStockFailure(params.symbol));
    }
    return edit(params.watchlistId, (current) {
      if (current.contains(params.symbol)) {
        return Err(
          DuplicateStockFailure(
            symbol: params.symbol,
            watchlistName: current.name,
          ),
        );
      }
      return Success(current.withStock(params.symbol, index: params.index));
    });
  }
}

final class RemoveStockParams extends Equatable {
  const RemoveStockParams({required this.watchlistId, required this.symbol});
  final String watchlistId;
  final String symbol;

  @override
  List<Object?> get props => [watchlistId, symbol];
}

final class RemoveStockFromWatchlist
    with _EditsWatchlist
    implements SyncUseCase<List<Watchlist>, RemoveStockParams> {
  const RemoveStockFromWatchlist(this.repository);
  @override
  final WatchlistRepository repository;

  @override
  Result<List<Watchlist>> call(RemoveStockParams params) => edit(
    params.watchlistId,
    (current) => Success(current.withoutStock(params.symbol)),
  );
}

final class ReorderStocksParams extends Equatable {
  const ReorderStocksParams({
    required this.watchlistId,
    required this.from,
    required this.to,
  });
  final String watchlistId;

  /// Current index of the stock.
  final int from;

  /// Index the stock should end up at.
  final int to;

  @override
  List<Object?> get props => [watchlistId, from, to];
}

final class ReorderWatchlistStocks
    with _EditsWatchlist
    implements SyncUseCase<List<Watchlist>, ReorderStocksParams> {
  const ReorderWatchlistStocks(this.repository);
  @override
  final WatchlistRepository repository;

  @override
  Result<List<Watchlist>> call(ReorderStocksParams params) =>
      edit(params.watchlistId, (current) {
        final length = current.symbols.length;
        if (params.from < 0 ||
            params.from >= length ||
            params.to < 0 ||
            params.to >= length) {
          return const Err(ValidationFailure('Invalid position'));
        }
        return Success(current.withStockMoved(params.from, params.to));
      });
}

final class ResetWatchlists implements SyncUseCase<List<Watchlist>, NoParams> {
  const ResetWatchlists(this._repository);
  final WatchlistRepository _repository;

  @override
  Result<List<Watchlist>> call(NoParams params) {
    _repository.save(_repository.defaults());
    return Success(_repository.watchlists);
  }
}
