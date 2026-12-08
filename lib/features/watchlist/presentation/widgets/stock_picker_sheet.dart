import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../market/domain/entities/stock.dart';
import '../../../market/presentation/bloc/market_bloc.dart';
import '../bloc/watchlist_bloc.dart';

/// Bottom sheet listing all tradable stocks with live LTP.
///
/// Tapping a stock adds it to the watchlist; stocks already in the list show
/// a check mark and are disabled. The sheet stays open to add several.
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
    return FractionallySizedBox(
      heightFactor: 0.8,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Add to "${name ?? ''}"',
                    style: Theme.of(context).textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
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
    void add() => context.read<WatchlistBloc>().add(
      WatchlistStockAdded(watchlistId: watchlistId, symbol: stock.symbol),
    );
    return ListTile(
      onTap: added ? null : add,
      title: Text(
        stock.symbol,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(stock.name, style: TextStyle(color: colors.textSecondary)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BlocSelector<MarketBloc, MarketState, String>(
            selector: (state) => MoneyFormatter.price(
              state.quoteOf(stock.symbol)?.lastPrice ?? stock.previousClose,
            ),
            builder: (context, price) => Text(
              price,
              style: AppTextStyles.numeric(
                Theme.of(context).textTheme.bodyMedium!,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: added ? 'Already added' : 'Add ${stock.symbol}',
            onPressed: added ? null : add,
            icon: Icon(
              added ? Icons.check_circle : Icons.add_circle_outline,
              color: added
                  ? colors.gain
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
