import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../market/domain/entities/quote.dart';
import '../../../portfolio/domain/entities/holding.dart';
import '../entities/holding_valuation.dart';
import '../entities/holdings_sort.dart';
import '../entities/holdings_summary.dart';
import '../entities/holdings_view.dart';
import '../repositories/holdings_preferences_repository.dart';

final class BuildHoldingsViewParams extends Equatable {
  const BuildHoldingsViewParams({
    required this.holdings,
    required this.quotes,
    required this.sort,
  });

  final Map<String, Holding> holdings;
  final Map<String, Quote> quotes;
  final HoldingsSort sort;

  @override
  List<Object?> get props => [holdings, quotes, sort];
}

/// Values every holding at the given prices, sorts them and totals them.
///
/// Pure and synchronous: cheap enough (10 rows) to run once per frame.
final class BuildHoldingsView
    implements SyncUseCase<HoldingsView, BuildHoldingsViewParams> {
  const BuildHoldingsView();

  @override
  Result<HoldingsView> call(BuildHoldingsViewParams params) {
    final rows = <String, HoldingValuation>{
      for (final holding in params.holdings.values)
        holding.symbol: HoldingValuation(
          holding: holding,
          quote: params.quotes[holding.symbol],
        ),
    };
    return Success(
      HoldingsView(
        rows: Map.unmodifiable(rows),
        sortedSymbols: List.unmodifiable(
          params.sort.apply(rows.values).map((row) => row.symbol),
        ),
        summary: HoldingsSummary.of(rows.values),
      ),
    );
  }
}

final class GetHoldingsSort implements SyncUseCase<HoldingsSort, NoParams> {
  const GetHoldingsSort(this._repository);

  final HoldingsPreferencesRepository _repository;

  @override
  Result<HoldingsSort> call(NoParams params) => Success(_repository.sort);
}

final class SaveHoldingsSort
    implements SyncUseCase<HoldingsSort, HoldingsSort> {
  const SaveHoldingsSort(this._repository);

  final HoldingsPreferencesRepository _repository;

  @override
  Result<HoldingsSort> call(HoldingsSort sort) => _repository.saveSort(sort);
}
