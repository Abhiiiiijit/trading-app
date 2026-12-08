import 'package:equatable/equatable.dart';

import '../../../../core/money/money.dart';

/// A tradable instrument.
final class Stock extends Equatable {
  const Stock({
    required this.symbol,
    required this.name,
    required this.previousClose,
  });

  final String symbol;
  final String name;

  /// Reference price that day change and change % are measured against.
  final Money previousClose;

  @override
  List<Object?> get props => [symbol, name, previousClose];
}
