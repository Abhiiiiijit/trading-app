import '../../../../core/result/result.dart';
import '../../../../core/utils/serial_task_queue.dart';
import '../../domain/entities/holdings_sort.dart';
import '../../domain/repositories/holdings_preferences_repository.dart';
import '../datasources/holdings_preferences_local_datasource.dart';

final class HoldingsPreferencesRepositoryImpl
    implements HoldingsPreferencesRepository {
  HoldingsPreferencesRepositoryImpl({required this._local})
    : _sort = _local.readSort() ?? HoldingsSort.initial;

  final HoldingsPreferencesLocalDataSource _local;
  final _writes = SerialTaskQueue();
  HoldingsSort _sort;

  @override
  HoldingsSort get sort => _sort;

  @override
  Result<HoldingsSort> saveSort(HoldingsSort sort) {
    _sort = sort;
    // A lost preference is harmless: keep the in-memory value and move on.
    _writes.run(() => _local.writeSort(sort)).ignore();
    return Success(sort);
  }
}
