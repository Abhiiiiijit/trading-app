import '../../../../core/error/exceptions.dart';
import '../../domain/entities/watchlist.dart';

/// JSON form of a [Watchlist].
final class WatchlistModel {
  const WatchlistModel({
    required this.id,
    required this.name,
    required this.symbols,
  });

  factory WatchlistModel.fromEntity(Watchlist watchlist) => WatchlistModel(
    id: watchlist.id,
    name: watchlist.name,
    symbols: watchlist.symbols,
  );

  /// Throws [CorruptDataException] if [json] does not have the right shape.
  factory WatchlistModel.fromJson(Object? json) {
    if (json
        case {
          'id': final String id,
          'name': final String name,
          'symbols': final List<Object?> symbols,
        }
        when symbols.every((s) => s is String)) {
      return WatchlistModel(
        id: id,
        name: name,
        symbols: symbols.cast<String>(),
      );
    }
    throw CorruptDataException('Invalid watchlist entry', json);
  }

  final String id;
  final String name;
  final List<String> symbols;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'symbols': symbols};

  Watchlist toEntity() => Watchlist(id: id, name: name, symbols: symbols);
}
