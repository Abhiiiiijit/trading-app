import '../../../../core/result/result.dart';
import '../entities/holdings_sort.dart';

/// Remembers how the user likes the holdings list sorted.
abstract interface class HoldingsPreferencesRepository {
  HoldingsSort get sort;

  /// Updates the in-memory value at once and saves it in the background.
  Result<HoldingsSort> saveSort(HoldingsSort sort);
}
