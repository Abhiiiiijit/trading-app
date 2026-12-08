import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../entities/portfolio.dart';

/// Stores the wallet, holdings and order history as a single unit.
abstract interface class PortfolioRepository {
  /// Current state (in memory, loaded at startup).
  Portfolio get portfolio;

  /// Emits the new portfolio after every change.
  Stream<Portfolio> watch();

  /// Makes [next] current immediately, then persists it.
  ///
  /// If saving fails the change is rolled back (unless something newer was
  /// committed meanwhile) and a [StorageFailure] is returned.
  Future<Result<Unit>> commit(Portfolio next);

  /// Problems found when loading saved data at startup.
  Stream<Failure> get failures;
}
