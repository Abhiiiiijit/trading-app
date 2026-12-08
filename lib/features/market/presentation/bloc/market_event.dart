part of 'market_bloc.dart';

sealed class MarketEvent extends Equatable {
  const MarketEvent();

  @override
  List<Object?> get props => [];
}

/// Start listening to the feed. Safe to add more than once.
final class MarketSubscriptionRequested extends MarketEvent {
  const MarketSubscriptionRequested();
}

/// Internal: one frame's worth of coalesced quotes.
final class _MarketQuotesFlushed extends MarketEvent {
  const _MarketQuotesFlushed(this.quotes);

  final Map<String, Quote> quotes;

  @override
  List<Object?> get props => [quotes];
}
