part of 'order_ticket_cubit.dart';

enum OrderTicketStatus { editing, submitting, success }

final class OrderTicketState extends Equatable {
  const OrderTicketState({
    required this.stock,
    required this.quote,
    required this.side,
    required this.portfolio,
    this.quantityInput = '',
    this.check = const OrderCheck(),
    this.showErrors = false,
    this.status = OrderTicketStatus.editing,
    this.executedOrder,
    this.submitFailure,
  });

  final Stock stock;

  /// Live quote; updates on every tick while the ticket is open.
  final Quote quote;
  final OrderSide side;
  final Portfolio portfolio;
  final String quantityInput;

  /// Validation of [quantityInput] against [quote] and [portfolio].
  final OrderCheck check;

  /// Show "Enter a quantity" etc. even before the user typed (after a submit
  /// attempt).
  final bool showErrors;
  final OrderTicketStatus status;
  final Order? executedOrder;

  /// Why the last submit failed (e.g. the price moved past the balance).
  final Failure? submitFailure;

  Money get availableBalance => portfolio.balance;
  int get heldQuantity => portfolio.quantityHeld(stock.symbol);

  /// quantity × live LTP, or null while the quantity is invalid.
  Money? get estimatedValue => check.value;

  bool get canSubmit => status == OrderTicketStatus.editing && check.isValid;

  /// The inline error to display under the quantity field, if any.
  String? get errorText {
    if (submitFailure != null) return submitFailure!.message;
    if (!showErrors && quantityInput.isEmpty) return null;
    return check.failure?.message;
  }

  OrderTicketState copyWith({
    Quote? quote,
    OrderSide? side,
    Portfolio? portfolio,
    String? quantityInput,
    OrderCheck? check,
    bool? showErrors,
    OrderTicketStatus? status,
    Order? executedOrder,
    Failure? Function()? submitFailure,
  }) {
    return OrderTicketState(
      stock: stock,
      quote: quote ?? this.quote,
      side: side ?? this.side,
      portfolio: portfolio ?? this.portfolio,
      quantityInput: quantityInput ?? this.quantityInput,
      check: check ?? this.check,
      showErrors: showErrors ?? this.showErrors,
      status: status ?? this.status,
      executedOrder: executedOrder ?? this.executedOrder,
      submitFailure: submitFailure == null
          ? this.submitFailure
          : submitFailure(),
    );
  }

  @override
  List<Object?> get props => [
    stock,
    quote,
    side,
    portfolio,
    quantityInput,
    check,
    showErrors,
    status,
    executedOrder,
    submitFailure,
  ];
}
