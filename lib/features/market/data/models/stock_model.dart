import '../../../../core/money/money.dart';
import '../../domain/entities/stock.dart';

final class StockModel {
  const StockModel({
    required this.symbol,
    required this.name,
    required this.previousClosePaise,
  });

  final String symbol;
  final String name;
  final int previousClosePaise;

  Stock toEntity() => Stock(
    symbol: symbol,
    name: name,
    previousClose: Money.fromPaise(previousClosePaise),
  );
}
