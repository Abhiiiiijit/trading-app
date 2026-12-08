import 'dart:async';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/utils/serial_task_queue.dart';
import '../../domain/entities/portfolio.dart';
import '../../domain/repositories/portfolio_repository.dart';
import '../datasources/portfolio_local_datasource.dart';

final class PortfolioRepositoryImpl implements PortfolioRepository {
  /// Loads the saved portfolio immediately (storage reads are synchronous).
  PortfolioRepositoryImpl({required this._local}) {
    try {
      _portfolio = _local.read() ?? Portfolio.initial();
    } on CorruptDataException {
      _portfolio = Portfolio.initial();
      _startupFailure = const StorageFailure(
        'Saved portfolio could not be read and was reset',
      );
    }
  }

  final PortfolioLocalDataSource _local;
  final _writes = SerialTaskQueue();
  final _changes = StreamController<Portfolio>.broadcast(sync: true);
  late Portfolio _portfolio;
  Failure? _startupFailure;

  @override
  Portfolio get portfolio => _portfolio;

  @override
  Stream<Portfolio> watch() => _changes.stream;

  @override
  Future<Result<Unit>> commit(Portfolio next) async {
    final previous = _portfolio;
    _set(next);
    try {
      await _writes.run(() => _local.write(next));
      return const Success(unit);
    } on Object {
      // Undo only if nothing newer was committed in the meantime.
      if (identical(_portfolio, next)) _set(previous);
      return const Err(StorageFailure('Could not save. Please try again.'));
    }
  }

  void _set(Portfolio portfolio) {
    _portfolio = portfolio;
    _changes.add(portfolio);
  }

  @override
  Stream<Failure> get failures async* {
    final startup = _startupFailure;
    if (startup != null) {
      _startupFailure = null;
      yield startup;
    }
  }
}
