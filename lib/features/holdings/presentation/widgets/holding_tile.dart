import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/widgets/change_text.dart';
import '../../../../core/widgets/flash_on_change.dart';
import '../../../../core/widgets/stock_logo.dart';
import '../../../market/domain/entities/quote.dart';
import '../../domain/entities/holding_valuation.dart';
import '../bloc/holdings_bloc.dart';

/// One position, bound to its own symbol.
///
/// ```
/// INFY                               +₹105.00
/// 10 sh · Avg 1,500.00               ▲ +0.70%
/// LTP 1,510.50  ▲ +0.42%      Value ₹15,105.00
/// ```
class HoldingTile extends StatelessWidget {
  const HoldingTile({super.key, required this.symbol, this.onTap});

  final String symbol;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: BlocSelector<HoldingsBloc, HoldingsState, HoldingValuation?>(
        selector: (state) => state.rowOf(symbol),
        builder: (context, row) => row == null
            ? const SizedBox.shrink()
            : InkWell(
                onTap: onTap,
                child: _Content(row: row),
              ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.row});

  final HoldingValuation row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.marketColors;
    final secondary = theme.textTheme.bodySmall!.copyWith(
      color: colors.textSecondary,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: StockLogo(row.symbol),
          ),
          const SizedBox(width: 12),
          Expanded(child: _details(context, theme, colors, secondary)),
        ],
      ),
    );
  }

  Widget _details(
    BuildContext context,
    ThemeData theme,
    MarketColors colors,
    TextStyle secondary,
  ) {
    final quote = row.quote;
    final pnl = row.pnl;
    final pnlPercent = row.pnlPercent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                row.symbol,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (pnl != null)
              ChangeAmountText(
                pnl,
                key: ValueKey('pnl-${row.symbol}'),
                withSymbol: true,
                style: theme.textTheme.titleSmall!.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(
              child: Text(
                '${MoneyFormatter.quantity(row.quantity)} sh · Avg '
                '${MoneyFormatter.price(row.averagePrice)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.numeric(secondary),
              ),
            ),
            if (pnlPercent != null)
              ChangePercentText(
                pnlPercent,
                directionSign: pnl?.sign,
                style: theme.textTheme.bodySmall,
              ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            // The LTP group shrinks to fit rather than overflow.
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (quote == null)
                      Text(
                        'Price unavailable',
                        style: secondary.copyWith(color: colors.textDisabled),
                      )
                    else ...[
                      Text('LTP ', style: secondary),
                      _FlashingPrice(quote: quote),
                      const SizedBox(width: 6),
                      ChangePercentText(
                        quote.changePercent,
                        directionSign: quote.change.sign,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              row.currentValue == null
                  ? 'Invested ${MoneyFormatter.format(row.invested)}'
                  : 'Value ${MoneyFormatter.format(row.currentValue!)}',
              style: AppTextStyles.numeric(secondary),
            ),
          ],
        ),
      ],
    );
  }
}

class _FlashingPrice extends StatelessWidget {
  const _FlashingPrice({required this.quote});

  final Quote quote;

  @override
  Widget build(BuildContext context) {
    return FlashOnChange(
      changeToken: quote.sequence,
      direction: switch (quote.direction) {
        TickDirection.up => FlashDirection.up,
        TickDirection.down => FlashDirection.down,
        TickDirection.unchanged => FlashDirection.none,
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
        child: Text(
          MoneyFormatter.price(quote.lastPrice),
          style: AppTextStyles.numeric(Theme.of(context).textTheme.bodySmall!)
              .copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
