part of 'holdings_bloc.dart';

sealed class HoldingsEvent extends Equatable {
  const HoldingsEvent();

  @override
  List<Object?> get props => [];
}

/// The user picked a sort field or flipped the direction.
final class HoldingsSortChanged extends HoldingsEvent {
  const HoldingsSortChanged(this.sort);

  final HoldingsSort sort;

  @override
  List<Object?> get props => [sort];
}

/// Re-applies the current sort at the latest prices.
final class HoldingsResortRequested extends HoldingsEvent {
  const HoldingsResortRequested();
}

final class _HoldingsPortfolioChanged extends HoldingsEvent {
  const _HoldingsPortfolioChanged(this.portfolio);

  final Portfolio portfolio;

  @override
  List<Object?> get props => [portfolio];
}

final class _HoldingsQuotesFlushed extends HoldingsEvent {
  const _HoldingsQuotesFlushed(this.quotes);

  final Map<String, Quote> quotes;

  @override
  List<Object?> get props => [quotes];
}
