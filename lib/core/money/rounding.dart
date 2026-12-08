/// Integer division that rounds half away from zero (commercial rounding).
///
/// Used wherever an exact integer ratio has to be expressed in a smaller unit,
/// e.g. average cost per share in paise or a percentage in basis points.
int divideRoundHalfUp(int numerator, int denominator) {
  if (denominator == 0) {
    throw ArgumentError.value(denominator, 'denominator', 'must not be zero');
  }
  final negative = (numerator < 0) != (denominator < 0);
  final n = numerator.abs();
  final d = denominator.abs();
  final quotient = n ~/ d;
  final remainder = n % d;
  final rounded = remainder * 2 >= d ? quotient + 1 : quotient;
  return negative ? -rounded : rounded;
}
