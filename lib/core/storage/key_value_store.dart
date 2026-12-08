import 'package:shared_preferences/shared_preferences.dart';

import '../error/exceptions.dart';

/// Minimal string key-value storage used by local data sources.
abstract interface class KeyValueStore {
  String? read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// [KeyValueStore] backed by `shared_preferences`.
final class SharedPreferencesKeyValueStore implements KeyValueStore {
  const SharedPreferencesKeyValueStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) async {
    final bool ok;
    try {
      ok = await _prefs.setString(key, value);
    } on Object catch (e) {
      throw StorageException('Could not save "$key"', e);
    }
    if (!ok) throw StorageException('Could not save "$key"');
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _prefs.remove(key);
    } on Object catch (e) {
      throw StorageException('Could not delete "$key"', e);
    }
  }
}

/// In-memory [KeyValueStore], handy for tests.
final class InMemoryKeyValueStore implements KeyValueStore {
  InMemoryKeyValueStore([Map<String, String>? initial])
      : _values = {...?initial};

  final Map<String, String> _values;

  Map<String, String> get values => Map.unmodifiable(_values);

  @override
  String? read(String key) => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}
