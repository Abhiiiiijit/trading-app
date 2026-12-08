/// A raw tick as emitted by a market feed.
final class PriceTickModel {
  const PriceTickModel({
    required this.symbol,
    required this.pricePaise,
    required this.sequence,
  });

  final String symbol;
  final int pricePaise;
  final int sequence;
}
