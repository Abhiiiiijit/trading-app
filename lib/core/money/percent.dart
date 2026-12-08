import 'package:equatable/equatable.dart';

import 'money.dart';
import 'rounding.dart';

/// A percentage stored as integer basis points (1 bp = 0.01 %).
///
/// Two decimal places is what the UI shows, so storing basis points keeps the
/// value exact all the way to the screen.
final class Percent extends Equatable implements Comparable<Percent> {
  const Percent.fromBasisPoints(this.basisPoints);

  /// `part / whole × 100`, rounded half-up to 0.01 %. A zero [whole] yields 0 %.
  factory Percent.ratio(Money part, Money whole) {
    if (whole.isZero) return zero;
    return Percent.fromBasisPoints(
      divideRoundHalfUp(part.paise * 10000, whole.paise),
    );
  }

  static const zero = Percent.fromBasisPoints(0);

  final int basisPoints;

  int get sign => basisPoints.sign;

  @override
  int compareTo(Percent other) => basisPoints.compareTo(other.basisPoints);

  @override
  List<Object?> get props => [basisPoints];
}
