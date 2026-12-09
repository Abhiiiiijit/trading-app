import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The Candle app mark: three candlesticks on a midnight tile.
///
/// The same art as the launcher icon (`assets/brand/candle.svg`), so the
/// header, the About screen and the home-screen icon match.
class CandleMark extends StatelessWidget {
  const CandleMark({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/brand/candle.svg',
      width: size,
      height: size,
      semanticsLabel: 'Candle',
    );
  }
}
