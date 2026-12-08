import 'money.dart';
import 'percent.dart';

/// Formats [Money], [Percent] and quantities for display, Indian style.
///
/// Implemented with integer arithmetic only, so a formatted value is always
/// exactly the stored value.
abstract final class MoneyFormatter {
  static const rupee = '₹';

  /// `₹1,23,456.75`, `-₹12.40`; with [signed] positives get a leading `+`.
  static String format(
    Money money, {
    bool signed = false,
    bool withSymbol = true,
  }) {
    final abs = money.paise.abs();
    final rupees = groupIndian(abs ~/ 100);
    final paise = (abs % 100).toString().padLeft(2, '0');
    final sign = money.isNegative
        ? '-'
        : (signed && money.isPositive ? '+' : '');
    return '$sign${withSymbol ? rupee : ''}$rupees.$paise';
  }

  /// Price without the rupee symbol: `2,945.35`.
  static String price(Money money) => format(money, withSymbol: false);

  /// `+0.42%`, `-1.05%`, `0.00%`.
  static String percent(Percent percent, {bool signed = true}) {
    final abs = percent.basisPoints.abs();
    final whole = groupIndian(abs ~/ 100);
    final fraction = (abs % 100).toString().padLeft(2, '0');
    final sign = percent.basisPoints < 0
        ? '-'
        : (signed && percent.basisPoints > 0 ? '+' : '');
    return '$sign$whole.$fraction%';
  }

  static String quantity(int quantity) =>
      '${quantity < 0 ? '-' : ''}${groupIndian(quantity.abs())}';

  /// Groups digits the Indian way: 1,23,45,678.
  static String groupIndian(int value) {
    assert(value >= 0, 'groupIndian expects a non-negative value');
    final digits = value.toString();
    if (digits.length <= 3) return digits;
    final lastThree = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    return '${groups.join(',')},$lastThree';
  }
}
