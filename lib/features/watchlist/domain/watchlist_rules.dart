import '../../../core/error/failures.dart';
import '../../../core/result/result.dart';
import 'entities/watchlist.dart';

abstract final class WatchlistRules {
  static const maxWatchlists = 10;
  static const maxNameLength = 30;

  /// Returns the trimmed name, or a [WatchlistNameFailure].
  ///
  /// Names must be non-empty, at most [maxNameLength] characters and unique
  /// (case-insensitive) among [existing], ignoring [excludingId] (for rename).
  static Result<String> validateName(
    String raw,
    List<Watchlist> existing, {
    String? excludingId,
  }) {
    final name = raw.trim();
    if (name.isEmpty) {
      return const Err(WatchlistNameFailure("Name can't be empty"));
    }
    if (name.length > maxNameLength) {
      return const Err(
        WatchlistNameFailure('Name must be at most $maxNameLength characters'),
      );
    }
    final lower = name.toLowerCase();
    final taken = existing.any(
      (w) => w.id != excludingId && w.name.toLowerCase() == lower,
    );
    if (taken) {
      return Err(
        WatchlistNameFailure('A watchlist named "$name" already exists'),
      );
    }
    return Success(name);
  }
}
