import 'package:equatable/equatable.dart';

import '../../../../core/money/money.dart';
import '../../../../core/money/percent.dart';
import '../../../market/domain/entities/quote.dart';
import '../../../portfolio/domain/entities/holding.dart';

/// A holding marked to its live price.
///
/// Every figure is derived from integer paise: current value is
/// `LTP × quantity`, P&L is `current value − invested`, so the numbers on
/// screen always add up exactly. [quote] is `null` when no price is known;
/// the live figures are then `null` too rather than a misleading zero.
final class HoldingValuation extends Equatable {
  const HoldingValuation({required this.holding, required this.quote});

  final Holding holding;
  final Quote? quote;

  String get symbol => holding.symbol;
  int get quantity => holding.quantity;
  Money get invested => holding.investedAmount;
  Money get averagePrice => holding.averagePrice;

  bool get isPriced => quote != null;
  Money? get lastPrice => quote?.lastPrice;

  Money? get currentValue => quote?.lastPrice.times(quantity);

  /// Unrealised profit or loss: current value − invested.
  Money? get pnl {
    final value = currentValue;
    return value == null ? null : value - invested;
  }

  Percent? get pnlPercent {
    final profit = pnl;
    return profit == null ? null : Percent.ratio(profit, invested);
  }

  /// Today's move on the whole position: (LTP − previous close) × quantity.
  Money? get dayPnl => quote?.change.times(quantity);

  Percent? get dayChangePercent => quote?.changePercent;

  @override
  List<Object?> get props => [holding, quote];
}
