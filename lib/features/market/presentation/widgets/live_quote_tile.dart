import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/widgets/change_text.dart';
import '../../../../core/widgets/flash_on_change.dart';
import '../../../../core/widgets/stock_logo.dart';
import '../../domain/entities/quote.dart';
import '../bloc/market_bloc.dart';

/// A live quote row: logo, symbol and name, LTP with a flash, and the
/// day's change.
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
    this.trailing,
    this.showName = true,
    this.highlight = '',
  });

  final String symbol;
  final VoidCallback? onTap;

  /// Shown before the logo (e.g. a drag handle).
  final Widget? leading;

  /// Shown after the price (e.g. an add button).
  final Widget? trailing;
  final bool showName;

  /// Text to emphasise in the symbol and name (a search query).
  final String highlight;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(leading == null ? 16 : 4, 10, 16, 10),
          child: Row(
            children: [
              ?leading,
              StockLogo(symbol),
              const SizedBox(width: 12),
              Expanded(
                child: _SymbolCell(
                  symbol: symbol,
                  showName: showName,
                  highlight: highlight,
                ),
              ),
              const SizedBox(width: 8),
              BlocSelector<MarketBloc, MarketState, Quote?>(
                selector: (state) => state.quoteOf(symbol),
                builder: (context, quote) => quote == null
                    ? const _Unavailable()
                    : _PriceCells(quote: quote),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

class _SymbolCell extends StatelessWidget {
  const _SymbolCell({
    required this.symbol,
    required this.showName,
    required this.highlight,
  });

  final String symbol;
  final bool showName;
  final String highlight;

  /// [text] with the first case-insensitive match of [highlight] emphasised.
  TextSpan _span(String text, TextStyle emphasis) {
    final at = highlight.isEmpty
        ? -1
        : text.toLowerCase().indexOf(highlight.toLowerCase());
    if (at < 0) return TextSpan(text: text);
    final end = at + highlight.length;
    return TextSpan(
      children: [
        TextSpan(text: text.substring(0, at)),
        TextSpan(text: text.substring(at, end), style: emphasis),
        TextSpan(text: text.substring(end)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = showName
        ? context.select<MarketBloc, String?>(
            (bloc) => bloc.state.stockOf(symbol)?.name,
          )
        : null;
    final emphasis = TextStyle(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.w800,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          _span(symbol, emphasis),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        if (name != null)
          Text.rich(
            _span(name, emphasis),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        FlashOnChange(
          changeToken: quote.sequence,
          direction: switch (quote.direction) {
            TickDirection.up => FlashDirection.up,
            TickDirection.down => FlashDirection.down,
            TickDirection.unchanged => FlashDirection.none,
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            child: Text(
              MoneyFormatter.price(quote.lastPrice),
              textAlign: TextAlign.end,
              maxLines: 1,
              style: AppTextStyles.numeric(textTheme.titleSmall!)
                  .copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ChangeAmountText(quote.change, style: small),
              const SizedBox(width: 6),
              ChangePercentText(
                quote.changePercent,
                directionSign: quote.change.sign,
                style: small,
              ),
            ],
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
