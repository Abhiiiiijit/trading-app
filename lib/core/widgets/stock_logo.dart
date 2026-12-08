import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// A company's logo on a white rounded tile, sized for lists and cards.
///
/// Stocks without a bundled logo get a neutral emblem on a tinted tile, so
/// rows keep the same shape either way.
class StockLogo extends StatelessWidget {
  const StockLogo(this.symbol, {super.key, this.size = 40});

  final String symbol;
  final double size;

  /// Symbols with a file in `assets/logos/`.
  static const bundled = {
    'RELIANCE',
    'TCS',
    'INFY',
    'HDFCBANK',
    'ICICIBANK',
    'SBIN',
    'ITC',
    'BHARTIARTL',
    'AXISBANK',
  };

  /// How much of the tile each wordmark should fill (wide marks need more).
  static const _fill = {'INFY': 0.84, 'TCS': 0.72, 'ITC': 0.66, 'SBIN': 0.64};

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size > 36 ? 12 : 10);
    final hasLogo = bundled.contains(symbol);
    final scheme = Theme.of(context).colorScheme;
    final inner = size * (_fill[symbol] ?? 0.6);
    return Semantics(
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: hasLogo ? Colors.white : scheme.secondaryContainer,
          borderRadius: radius,
          border: Border.all(color: const Color(0x1F000000)),
        ),
        child: hasLogo
            ? SvgPicture.asset(
                'assets/logos/$symbol.svg',
                width: inner,
                height: inner,
              )
            : Icon(
                Icons.settings_outlined,
                size: size * 0.54,
                color: scheme.onSecondaryContainer,
              ),
      ),
    );
  }
}
