import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/widgets/change_text.dart';
import '../../domain/entities/quote.dart';
import '../../domain/entities/stock.dart';
import '../bloc/market_bloc.dart';

/// A horizontally scrolling strip of every stock's live price.
class TickerStrip extends StatelessWidget {
  const TickerStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final stocks = context.select<MarketBloc, List<Stock>>(
      (bloc) => bloc.state.stocks,
    );
    return SizedBox(
      height: 64,
      child: ListView.separated(
        key: const PageStorageKey('ticker-strip'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        itemCount: stocks.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) =>
            _TickerChip(symbol: stocks[index].symbol),
      ),
    );
  }
}

class _TickerChip extends StatelessWidget {
  const _TickerChip({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return RepaintBoundary(
      child: Material(
        color: scheme.surfaceContainer.withValues(alpha: 0.7),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: InkWell(
          key: ValueKey('ticker-$symbol'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => AppRouter.openOrderTicket(context, symbol),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: BlocSelector<MarketBloc, MarketState, Quote?>(
              selector: (state) => state.quoteOf(symbol),
              builder: (context, quote) => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    symbol,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (quote != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          MoneyFormatter.price(quote.lastPrice),
                          style: AppTextStyles.numeric(
                            theme.textTheme.labelLarge!,
                          ).copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 6),
                        ChangePercentText(
                          quote.changePercent,
                          directionSign: quote.change.sign,
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
