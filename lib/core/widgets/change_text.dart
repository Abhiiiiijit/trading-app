import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../money/money.dart';
import '../money/money_formatter.dart';
import '../money/percent.dart';

/// Signed money change, coloured by direction: `+12.40`.
class ChangeAmountText extends StatelessWidget {
  const ChangeAmountText(
    this.amount, {
    super.key,
    this.style,
    this.withSymbol = false,
    this.textAlign = TextAlign.end,
  });

  final Money amount;
  final TextStyle? style;
  final bool withSymbol;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodyMedium!;
    return Text(
      MoneyFormatter.format(amount, signed: true, withSymbol: withSymbol),
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.fade,
      softWrap: false,
      style: AppTextStyles.numeric(base)
          .copyWith(color: context.marketColors.forSign(amount.sign)),
    );
  }
}

/// Signed percentage with a direction arrow: `▲ +0.42%`.
///
/// The arrow means direction is never communicated by colour alone.
class ChangePercentText extends StatelessWidget {
  const ChangePercentText(
    this.percent, {
    super.key,
    this.style,
    this.showArrow = true,
    this.textAlign = TextAlign.end,
    this.directionSign,
  });

  final Percent percent;

  /// Direction to show when it differs from the rounded percentage, e.g. a
  /// +₹0.05 move that rounds to 0.00 % should still read as "up".
  final int? directionSign;
  final TextStyle? style;
  final bool showArrow;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodyMedium!;
    final sign = directionSign ?? percent.sign;
    final arrow = switch (sign) {
      > 0 => '▲ ',
      < 0 => '▼ ',
      _ => '',
    };
    return Text(
      '${showArrow ? arrow : ''}${MoneyFormatter.percent(percent)}',
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.fade,
      softWrap: false,
      style: AppTextStyles.numeric(base)
          .copyWith(color: context.marketColors.forSign(percent.sign)),
    );
  }
}
