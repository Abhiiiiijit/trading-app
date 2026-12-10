import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/widgets/change_text.dart';
import '../../../../core/widgets/stock_logo.dart';
import '../../../market/domain/entities/quote.dart';
import '../../../market/domain/entities/stock.dart';
import '../../../market/presentation/bloc/market_bloc.dart';
import '../bloc/watchlist_bloc.dart';

/// Bottom sheet listing all tradable stocks with live LTP.
///
/// Tapping a row (or its button) toggles the stock in the watchlist: + adds
/// it, the check mark removes it again, so a mis-tap is undone in place.
/// The header counts how many of the stocks are in the list. The sheet stays
/// open to add several.
Future<void> showStockPickerSheet(BuildContext context, String watchlistId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => StockPickerSheet(watchlistId: watchlistId),
  );
}

class StockPickerSheet extends StatelessWidget {
  const StockPickerSheet({super.key, required this.watchlistId});

  final String watchlistId;

  @override
  Widget build(BuildContext context) {
    final stocks = context.select<MarketBloc, List<Stock>>(
      (bloc) => bloc.state.stocks,
    );
    final name = context.select<WatchlistBloc, String?>(
      (bloc) => bloc.state.watchlists
          .where((w) => w.id == watchlistId)
          .firstOrNull
          ?.name,
    );
    final inList = context.select<WatchlistBloc, int>(
      (bloc) => stocks
          .where(
            (stock) => bloc.state.watchlists.any(
              (w) => w.id == watchlistId && w.contains(stock.symbol),
            ),
          )
          .length,
    );
    final theme = Theme.of(context);
    return FractionallySizedBox(
      heightFactor: 0.8,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add to "${name ?? ''}"',
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '$inList of ${stocks.length} in this list',
                        key: const ValueKey('picker-count'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.marketColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              itemCount: stocks.length,
              itemBuilder: (context, index) => _PickerRow(
                key: ValueKey(stocks[index].symbol),
                stock: stocks[index],
                watchlistId: watchlistId,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({super.key, required this.stock, required this.watchlistId});

  final Stock stock;
  final String watchlistId;

  @override
  Widget build(BuildContext context) {
    final colors = context.marketColors;
    final added = context.select<WatchlistBloc, bool>(
      (bloc) => bloc.state.watchlists.any(
        (w) => w.id == watchlistId && w.contains(stock.symbol),
      ),
    );
    void toggle() {
      final bloc = context.read<WatchlistBloc>();
      bloc.add(
        added
            ? WatchlistStockRemoved(
                watchlistId: watchlistId,
                symbol: stock.symbol,
              )
            : WatchlistStockAdded(
                watchlistId: watchlistId,
                symbol: stock.symbol,
              ),
      );
    }

    final primary = Theme.of(context).colorScheme.primary;
    final numeric = AppTextStyles.numeric(
      Theme.of(context).textTheme.bodyMedium!,
    );
    return ListTile(
      onTap: toggle,
      leading: StockLogo(stock.symbol, size: 40),
      title: Text(
        stock.symbol,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        stock.name,
        style: TextStyle(color: colors.textSecondary),
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BlocSelector<MarketBloc, MarketState, Quote?>(
            selector: (state) => state.quoteOf(stock.symbol),
            builder: (context, quote) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  MoneyFormatter.price(quote?.lastPrice ?? stock.previousClose),
                  style: numeric,
                ),
                if (quote != null)
                  ChangePercentText(
                    quote.changePercent,
                    directionSign: quote.change.sign,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            // Added uses the app's primary colour, not green: in a trading
            // app green means "price went up".
            tooltip: added ? 'Remove ${stock.symbol}' : 'Add ${stock.symbol}',
            onPressed: toggle,
            icon: Icon(
              added ? Icons.check_circle : Icons.add_circle_outline,
              color: primary,
            ),
          ),
        ],
      ),
    );
  }
}
