import 'package:material_ui/material_ui.dart';

/// Market-specific colours that Material's [ColorScheme] has no slot for.
///
/// Read them with `context.marketColors`. Gain/loss colours are reserved for
/// price direction and Buy/Sell; they are never used for decoration.
@immutable
class MarketColors extends ThemeExtension<MarketColors> {
  const MarketColors({
    required this.gain,
    required this.loss,
    required this.unchanged,
    required this.gainFlash,
    required this.lossFlash,
    required this.buy,
    required this.sell,
    required this.warning,
    required this.surfaceElevated,
    required this.divider,
    required this.textSecondary,
    required this.textDisabled,
    required this.live,
  });

  static const dark = MarketColors(
    gain: Color(0xFF1FC77E),
    loss: Color(0xFFFF5A5F),
    unchanged: Color(0xFF8B98A9),
    gainFlash: Color(0x2E1FC77E), // 18 %
    lossFlash: Color(0x2EFF5A5F), // 18 %
    buy: Color(0xFF12A366),
    sell: Color(0xFFE5484D),
    warning: Color(0xFFF5A524),
    surfaceElevated: Color(0xFF1A2230),
    divider: Color(0xFF243044),
    textSecondary: Color(0xFF8B98A9),
    textDisabled: Color(0xFF5A6676),
    live: Color(0xFF1FC77E),
  );

  static const light = MarketColors(
    gain: Color(0xFF0E9F6E),
    loss: Color(0xFFE02424),
    unchanged: Color(0xFF64748B),
    gainFlash: Color(0x240E9F6E), // 14 %
    lossFlash: Color(0x24E02424), // 14 %
    buy: Color(0xFF0E9F6E),
    sell: Color(0xFFE02424),
    warning: Color(0xFFB45309),
    surfaceElevated: Color(0xFFF0F3F8),
    divider: Color(0xFFE2E8F0),
    textSecondary: Color(0xFF64748B),
    textDisabled: Color(0xFFA0AEC0),
    live: Color(0xFF0E9F6E),
  );

  final Color gain;
  final Color loss;
  final Color unchanged;
  final Color gainFlash;
  final Color lossFlash;
  final Color buy;
  final Color sell;
  final Color warning;
  final Color surfaceElevated;
  final Color divider;
  final Color textSecondary;
  final Color textDisabled;
  final Color live;

  /// Colour for a signed value: positive → gain, negative → loss.
  Color forSign(int sign) => switch (sign) {
        > 0 => gain,
        < 0 => loss,
        _ => unchanged,
      };

  @override
  MarketColors copyWith({
    Color? gain,
    Color? loss,
    Color? unchanged,
    Color? gainFlash,
    Color? lossFlash,
    Color? buy,
    Color? sell,
    Color? warning,
    Color? surfaceElevated,
    Color? divider,
    Color? textSecondary,
    Color? textDisabled,
    Color? live,
  }) {
    return MarketColors(
      gain: gain ?? this.gain,
      loss: loss ?? this.loss,
      unchanged: unchanged ?? this.unchanged,
      gainFlash: gainFlash ?? this.gainFlash,
      lossFlash: lossFlash ?? this.lossFlash,
      buy: buy ?? this.buy,
      sell: sell ?? this.sell,
      warning: warning ?? this.warning,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      divider: divider ?? this.divider,
      textSecondary: textSecondary ?? this.textSecondary,
      textDisabled: textDisabled ?? this.textDisabled,
      live: live ?? this.live,
    );
  }

  @override
  MarketColors lerp(MarketColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return MarketColors(
      gain: l(gain, other.gain),
      loss: l(loss, other.loss),
      unchanged: l(unchanged, other.unchanged),
      gainFlash: l(gainFlash, other.gainFlash),
      lossFlash: l(lossFlash, other.lossFlash),
      buy: l(buy, other.buy),
      sell: l(sell, other.sell),
      warning: l(warning, other.warning),
      surfaceElevated: l(surfaceElevated, other.surfaceElevated),
      divider: l(divider, other.divider),
      textSecondary: l(textSecondary, other.textSecondary),
      textDisabled: l(textDisabled, other.textDisabled),
      live: l(live, other.live),
    );
  }
}

extension MarketColorsContext on BuildContext {
  MarketColors get marketColors => Theme.of(this).extension<MarketColors>()!;
}
