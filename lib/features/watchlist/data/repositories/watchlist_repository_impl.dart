import 'dart:async';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/serial_task_queue.dart';
import '../../domain/entities/watchlist.dart';
import '../../domain/repositories/watchlist_repository.dart';
import '../datasources/watchlist_local_datasource.dart';
import '../models/watchlist_model.dart';

final class WatchlistRepositoryImpl implements WatchlistRepository {
  /// Loads saved watchlists immediately (storage reads are synchronous).
  ///
  /// [knownSymbols] are the tradable stocks; anything else found in storage
  /// is dropped, as are duplicates within a list.
  WatchlistRepositoryImpl({required this._local, required this._knownSymbols}) {
    _load();
  }

  static const defaultWatchlistId = 'default';

  final WatchlistLocalDataSource _local;
  final Set<String> _knownSymbols;
  final _writes = SerialTaskQueue();
  final _failures = StreamController<Failure>.broadcast();
  Failure? _startupFailure;

  late List<Watchlist> _watchlists;

  void _load() {
    try {
      final saved = _local.read();
      if (saved == null) {
        save(defaults()); // first launch
      } else {
        _watchlists = List.unmodifiable(saved.map(_sanitize));
      }
    } on CorruptDataException {
      _startupFailure = const StorageFailure(
        'Saved watchlists could not be read and were reset',
      );
      save(defaults());
    }
  }

  Watchlist _sanitize(WatchlistModel model) {
    final seen = <String>{};
    return Watchlist(
      id: model.id,
      name: model.name.trim().isEmpty ? 'Watchlist' : model.name.trim(),
      symbols: [
        for (final s in model.symbols)
          if (_knownSymbols.contains(s) && seen.add(s)) s,
      ],
    );
  }

  @override
  List<Watchlist> get watchlists => _watchlists;

  @override
  void save(List<Watchlist> watchlists) {
    _watchlists = List.unmodifiable(watchlists);
    final snapshot = [
      for (final w in _watchlists) WatchlistModel.fromEntity(w),
    ];
    _writes.run(() => _local.write(snapshot)).catchError((Object _) {
      const failure = StorageFailure('Could not save your watchlists');
      // Nobody listening yet (e.g. the seed write at startup): keep it for
      // the first subscriber instead of dropping it.
      if (_failures.hasListener) {
        _failures.add(failure);
      } else {
        _startupFailure ??= failure;
      }
    });
  }

  @override
  List<Watchlist> defaults() => [
    Watchlist(
      id: defaultWatchlistId,
      name: 'My Watchlist',
      symbols: const [
        'RELIANCE',
        'TCS',
        'INFY',
        'HDFCBANK',
        'ICICIBANK',
      ].where(_knownSymbols.contains).toList(),
    ),
  ];

  @override
  Stream<Failure> get failures async* {
    final startup = _startupFailure;
    if (startup != null) {
      _startupFailure = null;
      yield startup;
    }
    yield* _failures.stream;
  }
}
