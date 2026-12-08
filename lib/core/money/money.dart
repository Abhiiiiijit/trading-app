import 'package:equatable/equatable.dart';

import 'rounding.dart';

/// An amount of Indian Rupees stored as a whole number of paise.
///
/// Every price, balance and P&L figure in the app is a [Money]. Because the
/// value is an integer, addition, subtraction and multiplication by a quantity
/// are exact: there is no floating-point drift anywhere in money logic.
final class Money extends Equatable implements Comparable<Money> {
  const Money.fromPaise(this.paise);

  factory Money.fromRupees(int rupees) => Money.fromPaise(rupees * 100);

  /// Parses a rupee amount such as `"2945.35"` exactly (at most 2 decimals).
  ///
  /// Throws a [FormatException] for anything else.
  factory Money.parse(String input) {
    final match = _pattern.firstMatch(input.trim());
    if (match == null) throw FormatException('Invalid amount', input);
    final negative = match.group(1) == '-';
    final rupees = int.parse(match.group(2)!);
    final fraction = int.parse((match.group(3) ?? '').padRight(2, '0'));
    final paise = rupees * 100 + fraction;
    return Money.fromPaise(negative ? -paise : paise);
  }

  static final _pattern = RegExp(r'^(-)?(\d+)(?:\.(\d{1,2}))?$');

  static const zero = Money.fromPaise(0);

  final int paise;

  bool get isZero => paise == 0;
  bool get isNegative => paise < 0;
  bool get isPositive => paise > 0;

  /// -1, 0 or 1.
  int get sign => paise.sign;

  Money operator +(Money other) => Money.fromPaise(paise + other.paise);
  Money operator -(Money other) => Money.fromPaise(paise - other.paise);
  Money operator -() => Money.fromPaise(-paise);

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  /// Exact multiplication by a share quantity.
  Money times(int quantity) => Money.fromPaise(paise * quantity);

  /// Division by a whole number, rounded half-up to the nearest paisa.
  Money dividedBy(int divisor) =>
      Money.fromPaise(divideRoundHalfUp(paise, divisor));

  /// `this × numerator ÷ denominator` with a single rounding step at the end.
  Money scaled(int numerator, int denominator) =>
      Money.fromPaise(divideRoundHalfUp(paise * numerator, denominator));

  /// How many whole units of [unitPrice] fit into this amount.
  int wholeUnitsOf(Money unitPrice) {
    if (!unitPrice.isPositive) return 0;
    return paise <= 0 ? 0 : paise ~/ unitPrice.paise;
  }

  Money abs() => paise < 0 ? -this : this;

  static Money sum(Iterable<Money> values) =>
      values.fold(zero, (total, value) => total + value);

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  List<Object?> get props => [paise];

  @override
  String toString() {
    final abs = paise.abs();
    final fraction = (abs % 100).toString().padLeft(2, '0');
    return 'Money(${paise < 0 ? '-' : ''}${abs ~/ 100}.$fraction)';
  }
}
