part of 'portfolio_bloc.dart';

sealed class PortfolioEvent extends Equatable {
  const PortfolioEvent();

  @override
  List<Object?> get props => [];
}

/// Restore ₹10,00,000 and clear holdings and orders (Debug settings).
final class PortfolioResetRequested extends PortfolioEvent {
  const PortfolioResetRequested();
}

final class _PortfolioChanged extends PortfolioEvent {
  const _PortfolioChanged(this.portfolio);
  final Portfolio portfolio;

  @override
  List<Object?> get props => [portfolio];
}

final class _PortfolioFailureReported extends PortfolioEvent {
  const _PortfolioFailureReported(this.failure);
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
