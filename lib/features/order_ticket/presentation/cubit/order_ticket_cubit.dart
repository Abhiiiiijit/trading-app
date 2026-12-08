import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/money/money.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../market/domain/entities/quote.dart';
import '../../../market/domain/entities/stock.dart';
import '../../../market/domain/usecases/market_usecases.dart';
import '../../../portfolio/domain/entities/order.dart';
import '../../../portfolio/domain/entities/order_side.dart';
import '../../../portfolio/domain/entities/portfolio.dart';
import '../../../portfolio/domain/services/order_validator.dart';
import '../../../portfolio/domain/usecases/portfolio_usecases.dart';

part 'order_ticket_state.dart';

/// Feature 3: the Buy/Sell form for one stock.
///
/// Listens to its stock's ticks and to the portfolio, and re-validates on
/// every tick, keystroke and side change, so the projected value and errors
/// such as "insufficient funds" are always current. Submission executes at
/// the LTP at that moment (see [PlaceMarketOrder]).
class OrderTicketCubit extends Cubit<OrderTicketState> {
  OrderTicketCubit({
    required Stock stock,
    OrderSide side = OrderSide.buy,
    required GetLatestQuote getLatestQuote,
    required WatchSymbolQuote watchSymbolQuote,
    required GetPortfolio getPortfolio,
    required WatchPortfolio watchPortfolio,
    required this._checkOrder,
    required this._getMaxQuantity,
    required this._placeOrder,
  }) : super(
         OrderTicketState(
           stock: stock,
           side: side,
           quote:
               getLatestQuote(stock.symbol).valueOrNull ?? Quote.opening(stock),
           portfolio: getPortfolio(noParams).valueOrNull!,
         ),
       ) {
    _subscriptions = [
      watchSymbolQuote(stock.symbol).listen(_onQuote),
      watchPortfolio(noParams).listen(_onPortfolio),
    ];
    _emitChecked(state); // validate the empty form so submit can explain why
  }

  final CheckOrder _checkOrder;
  final GetMaxOrderQuantity _getMaxQuantity;
  final PlaceMarketOrder _placeOrder;
  late final List<StreamSubscription<Object>> _subscriptions;

  void _onQuote(Quote quote) => _emitChecked(state.copyWith(quote: quote));

  void _onPortfolio(Portfolio portfolio) =>
      _emitChecked(state.copyWith(portfolio: portfolio));

  void sideChanged(OrderSide side) =>
      _emitChecked(state.copyWith(side: side, submitFailure: () => null));

  void quantityChanged(String input) => _emitChecked(
    state.copyWith(quantityInput: input, submitFailure: () => null),
  );

  void increment() {
    final current = state.check.quantity ?? 0;
    if (current >= OrderValidator.maxQuantityPerOrder) return;
    quantityChanged('${current + 1}');
  }

  void decrement() {
    final current = state.check.quantity ?? 1;
    quantityChanged('${current > 1 ? current - 1 : 1}');
  }

  /// Fills the largest valid quantity (affordable for Buy, held for Sell).
  void fillMax() {
    final max = _getMaxQuantity(
      MaxOrderQuantityParams(
        side: state.side,
        quote: state.quote,
        portfolio: state.portfolio,
      ),
    ).valueOrNull!;
    quantityChanged(max == 0 ? '' : '$max');
    if (max == 0) emit(state.copyWith(showErrors: true));
  }

  Future<void> submit() async {
    if (state.status != OrderTicketStatus.editing) return; // no double submit
    if (!state.check.isValid) {
      emit(state.copyWith(showErrors: true));
      return;
    }
    emit(state.copyWith(status: OrderTicketStatus.submitting));
    final result = await _placeOrder(
      PlaceOrderParams(
        symbol: state.stock.symbol,
        side: state.side,
        quantity: state.check.quantity!,
      ),
    );
    if (isClosed) return;
    switch (result) {
      case Success(value: final order):
        emit(
          state.copyWith(
            status: OrderTicketStatus.success,
            executedOrder: order,
          ),
        );
      case Err(:final failure):
        _emitChecked(
          state.copyWith(
            status: OrderTicketStatus.editing,
            submitFailure: () => failure,
            showErrors: true,
          ),
        );
    }
  }

  void _emitChecked(OrderTicketState next) {
    if (isClosed || state.status == OrderTicketStatus.success) return;
    final check = _checkOrder(
      CheckOrderParams(
        side: next.side,
        rawQuantity: next.quantityInput,
        quote: next.quote,
        portfolio: next.portfolio,
      ),
    ).valueOrNull!;
    emit(next.copyWith(check: check));
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
