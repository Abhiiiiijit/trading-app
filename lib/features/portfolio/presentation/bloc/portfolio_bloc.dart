import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/presentation/ui_message.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/portfolio.dart';
import '../../domain/usecases/portfolio_usecases.dart';

part 'portfolio_event.dart';
part 'portfolio_state.dart';

/// App-wide wallet, holdings and order history.
///
/// Mirrors the repository: any committed order (from any ticket) arrives here
/// through [WatchPortfolio], so every screen shows the same balance.
class PortfolioBloc extends Bloc<PortfolioEvent, PortfolioState> {
  PortfolioBloc({
    required GetPortfolio getPortfolio,
    required WatchPortfolio watchPortfolio,
    required WatchPortfolioFailures watchFailures,
    required this._resetPortfolio,
  }) : super(PortfolioState(portfolio: getPortfolio(noParams).valueOrNull!)) {
    on<_PortfolioChanged>(
      (event, emit) => emit(state.copyWith(portfolio: event.portfolio)),
    );
    on<_PortfolioFailureReported>(
      (event, emit) => _report(event.failure, emit),
    );
    on<PortfolioResetRequested>(_onResetRequested);
    _subscriptions = [
      watchPortfolio(noParams).listen((p) => add(_PortfolioChanged(p))),
      watchFailures(noParams).listen((f) => add(_PortfolioFailureReported(f))),
    ];
  }

  final ResetPortfolio _resetPortfolio;
  late final List<StreamSubscription<Object>> _subscriptions;
  int _messageId = 0;

  Future<void> _onResetRequested(
    PortfolioResetRequested event,
    Emitter<PortfolioState> emit,
  ) async {
    if (await _resetPortfolio(noParams) case Err(:final failure)) {
      _report(failure, emit);
    }
  }

  void _report(Failure failure, Emitter<PortfolioState> emit) =>
      emit(state.copyWith(message: UiMessage(++_messageId, failure.message)));

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
