import 'dart:convert';

import '../../../../core/error/exceptions.dart';
import '../../../../core/storage/key_value_store.dart';
import '../models/watchlist_model.dart';

/// Persists watchlists as one versioned JSON document.
final class WatchlistLocalDataSource {
  const WatchlistLocalDataSource(this._store);

  static const storageKey = 'watchlists';
  static const schemaVersion = 1;

  final KeyValueStore _store;

  /// The saved watchlists, or `null` if nothing has been saved yet.
  ///
  /// Throws [CorruptDataException] when the stored data can't be decoded.
  List<WatchlistModel>? read() {
    final raw = _store.read(storageKey);
    if (raw == null) return null;
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (e) {
      throw CorruptDataException('Watchlists are not valid JSON', e);
    }
    if (decoded case {
      'version': schemaVersion,
      'watchlists': final List<Object?> items,
    }) {
      return [for (final item in items) WatchlistModel.fromJson(item)];
    }
    throw const CorruptDataException('Unsupported watchlists format');
  }

  /// Throws [StorageException] if the write fails.
  Future<void> write(List<WatchlistModel> watchlists) => _store.write(
    storageKey,
    jsonEncode({
      'version': schemaVersion,
      'watchlists': [for (final w in watchlists) w.toJson()],
    }),
  );
}
