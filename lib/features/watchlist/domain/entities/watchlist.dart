import 'package:equatable/equatable.dart';

/// A named, ordered list of stock symbols.
///
/// Immutable: every operation returns a new instance.
final class Watchlist extends Equatable {
  Watchlist({
    required this.id,
    required this.name,
    List<String> symbols = const [],
  }) : symbols = List.unmodifiable(symbols);

  final String id;
  final String name;

  /// Symbols in display order.
  final List<String> symbols;

  bool get isEmpty => symbols.isEmpty;

  bool contains(String symbol) => symbols.contains(symbol);

  Watchlist renamed(String newName) =>
      Watchlist(id: id, name: newName, symbols: symbols);

  /// Adds [symbol] at [index] (clamped), or at the end.
  Watchlist withStock(String symbol, {int? index}) {
    final next = [...symbols];
    next.insert((index ?? next.length).clamp(0, next.length), symbol);
    return Watchlist(id: id, name: name, symbols: next);
  }

  Watchlist withoutStock(String symbol) => Watchlist(
    id: id,
    name: name,
    symbols: [
      for (final s in symbols)
        if (s != symbol) s,
    ],
  );

  /// Moves the stock at [from] so that it ends up at index [to].
  Watchlist withStockMoved(int from, int to) {
    final next = [...symbols];
    final symbol = next.removeAt(from);
    next.insert(to.clamp(0, next.length), symbol);
    return Watchlist(id: id, name: name, symbols: next);
  }

  @override
  List<Object?> get props => [id, name, symbols];
}
