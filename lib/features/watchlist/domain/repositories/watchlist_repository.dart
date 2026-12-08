import '../../../../core/error/failures.dart';
import '../entities/watchlist.dart';

/// Stores the user's watchlists.
///
/// Reads are synchronous from an in-memory copy loaded at startup. [save]
/// updates that copy immediately (so the UI can reflect a change in the same
/// frame, e.g. after a drag) and persists it in the background; write errors
/// are reported on [failures].
abstract interface class WatchlistRepository {
  List<Watchlist> get watchlists;

  void save(List<Watchlist> watchlists);

  /// The watchlists a new user starts with.
  List<Watchlist> defaults();

  /// Persistence problems, including unreadable data found at startup.
  Stream<Failure> get failures;
}
