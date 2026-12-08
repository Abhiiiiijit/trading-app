import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/widgets/change_text.dart';
import '../../../../core/widgets/flash_on_change.dart';
import '../../domain/entities/quote.dart';
import '../bloc/market_bloc.dart';

/// Column widths shared by the header and every quote row.
abstract final class QuoteColumns {
  static const symbolFlex = 9;
  static const ltpFlex = 7;
  static const changeFlex = 6;
  static const percentFlex = 7;
}

/// A dense live quote row: symbol (+ name), LTP, change, change %.
///
/// Binds to one symbol through a [BlocSelector], so a tick for any other stock
/// does not rebuild this row. Because the binding is by symbol, not by list
/// position, reordering rows can never show one stock's tick on another row.
class LiveQuoteTile extends StatelessWidget {
  const LiveQuoteTile({
    super.key,
    required this.symbol,
    this.onTap,
    this.leading,
    this.showName = true,
  });

  final String symbol;
  final VoidCallback? onTap;
  final Widget? leading;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(leading == null ? 16 : 4, 8, 16, 8),
          child: Row(
            children: [
              ?leading,
              Expanded(
                flex: QuoteColumns.symbolFlex,
                child: _SymbolCell(symbol: symbol, showName: showName),
              ),
              Expanded(
                flex:
                    QuoteColumns.ltpFlex +
                    QuoteColumns.changeFlex +
                    QuoteColumns.percentFlex,
                child: BlocSelector<MarketBloc, MarketState, Quote?>(
                  selector: (state) => state.quoteOf(symbol),
                  builder: (context, quote) => quote == null
                      ? const _Unavailable()
                      : _PriceCells(quote: quote),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SymbolCell extends StatelessWidget {
  const _SymbolCell({required this.symbol, required this.showName});

  final String symbol;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = showName
        ? context.select<MarketBloc, String?>(
            (bloc) => bloc.state.stockOf(symbol)?.name,
          )
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          symbol,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        if (name != null)
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.marketColors.textSecondary,
            ),
          ),
      ],
    );
  }
}

class _PriceCells extends StatelessWidget {
  const _PriceCells({required this.quote});

  final Quote quote;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final small = textTheme.bodySmall!;
    return Row(
      children: [
        Expanded(
          flex: QuoteColumns.ltpFlex,
          child: FlashOnChange(
            changeToken: quote.sequence,
            direction: switch (quote.direction) {
              TickDirection.up => FlashDirection.up,
              TickDirection.down => FlashDirection.down,
              TickDirection.unchanged => FlashDirection.none,
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                MoneyFormatter.price(quote.lastPrice),
                textAlign: TextAlign.end,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.fade,
                style: AppTextStyles.numeric(textTheme.titleSmall!)
                    .copyWith(fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ),
        Expanded(
          flex: QuoteColumns.changeFlex,
          child: ChangeAmountText(quote.change, style: small),
        ),
        Expanded(
          flex: QuoteColumns.percentFlex,
          child: ChangePercentText(
            quote.changePercent,
            directionSign: quote.change.sign,
            style: small,
          ),
        ),
      ],
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable();

  @override
  Widget build(BuildContext context) => Text(
    'Price unavailable',
    textAlign: TextAlign.end,
    style: Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.marketColors.textDisabled),
  );
}

/// Column header matching [LiveQuoteTile]'s layout.
class QuoteHeader extends StatelessWidget {
  const QuoteHeader({super.key, this.leadingWidth = 0});

  final double leadingWidth;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: context.marketColors.textSecondary,
      letterSpacing: 0.6,
    );
    Widget cell(String text, int flex, {TextAlign align = TextAlign.end}) =>
        Expanded(
          flex: flex,
          child: Text(text, textAlign: align, style: style),
        );
    return Padding(
      padding: EdgeInsets.fromLTRB(16 + leadingWidth, 8, 16, 8),
      child: Row(
        children: [
          cell('SYMBOL', QuoteColumns.symbolFlex, align: TextAlign.start),
          cell('LTP', QuoteColumns.ltpFlex),
          cell('CHG', QuoteColumns.changeFlex),
          cell('CHG%', QuoteColumns.percentFlex),
        ],
      ),
    );
  }
}
