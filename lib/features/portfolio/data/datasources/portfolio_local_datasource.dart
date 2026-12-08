import 'dart:convert';

import '../../../../core/error/exceptions.dart';
import '../../../../core/storage/key_value_store.dart';
import '../../domain/entities/portfolio.dart';
import '../models/portfolio_model.dart';

/// Persists the whole portfolio as one JSON document, so a wallet change,
/// holding change and new order are always saved together.
final class PortfolioLocalDataSource {
  const PortfolioLocalDataSource(this._store);

  static const storageKey = 'portfolio';

  final KeyValueStore _store;

  /// `null` if nothing was saved yet; throws [CorruptDataException] if the
  /// stored data can't be decoded.
  Portfolio? read() {
    final raw = _store.read(storageKey);
    if (raw == null) return null;
    try {
      return PortfolioModel.fromJson(jsonDecode(raw));
    } on FormatException catch (e) {
      throw CorruptDataException('Portfolio is not valid JSON', e);
    }
  }

  Future<void> write(Portfolio portfolio) =>
      _store.write(storageKey, jsonEncode(PortfolioModel.toJson(portfolio)));
}
