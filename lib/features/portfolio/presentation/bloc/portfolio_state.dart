part of 'portfolio_bloc.dart';

final class PortfolioState extends Equatable {
  const PortfolioState({required this.portfolio, this.message});

  final Portfolio portfolio;
  final UiMessage? message;

  PortfolioState copyWith({Portfolio? portfolio, UiMessage? message}) =>
      PortfolioState(
        portfolio: portfolio ?? this.portfolio,
        message: message ?? this.message,
      );

  @override
  List<Object?> get props => [portfolio, message];
}
