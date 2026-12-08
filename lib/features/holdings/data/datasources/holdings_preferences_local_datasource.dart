import 'dart:convert';

import '../../../../core/storage/key_value_store.dart';
import '../../domain/entities/holdings_sort.dart';

/// Stores the holdings sort choice as a small JSON object.
final class HoldingsPreferencesLocalDataSource {
  const HoldingsPreferencesLocalDataSource(this._store);

  static const storageKey = 'holdings_sort';

  final KeyValueStore _store;

  /// The saved sort, or `null` if none was saved or it can't be read
  /// (a preference isn't worth an error message: the default is used).
  HoldingsSort? readSort() {
    final raw = _store.read(storageKey);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw);
      if (json case {'field': final String name, 'descending': final bool d}) {
        for (final field in HoldingsSortField.values) {
          if (field.name == name) return HoldingsSort(field, descending: d);
        }
      }
    } on FormatException {
      // fall through to the default
    }
    return null;
  }

  Future<void> writeSort(HoldingsSort sort) => _store.write(
    storageKey,
    jsonEncode({'field': sort.field.name, 'descending': sort.descending}),
  );
}
