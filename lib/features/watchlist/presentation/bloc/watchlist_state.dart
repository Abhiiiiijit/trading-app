part of 'watchlist_bloc.dart';

final class WatchlistState extends Equatable {
  const WatchlistState({
    required this.watchlists,
    this.selectedId,
    this.message,
  });

  final List<Watchlist> watchlists;
  final String? selectedId;

  /// Latest error to show; a new [UiMessage.id] means "show again".
  final UiMessage? message;

  Watchlist? get selected {
    for (final watchlist in watchlists) {
      if (watchlist.id == selectedId) return watchlist;
    }
    return null;
  }

  WatchlistState copyWith({
    List<Watchlist>? watchlists,
    String? Function()? selectedId,
    UiMessage? message,
  }) {
    return WatchlistState(
      watchlists: watchlists ?? this.watchlists,
      selectedId: selectedId == null ? this.selectedId : selectedId(),
      message: message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [watchlists, selectedId, message];
}
