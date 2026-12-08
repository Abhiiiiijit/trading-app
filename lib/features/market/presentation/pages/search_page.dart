import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../watchlist/domain/entities/watchlist.dart';
import '../../../watchlist/presentation/bloc/watchlist_bloc.dart';
import '../../domain/entities/stock.dart';
import '../bloc/market_bloc.dart';
import '../cubit/recently_viewed_cubit.dart';
import '../widgets/live_quote_tile.dart';

/// Find a stock by symbol or company name; tap to trade, + to watch.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Stocks whose symbol or name contains [query], symbol prefixes first.
  static List<Stock> filter(List<Stock> stocks, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return stocks;
    final matches = [
      for (final s in stocks)
        if (s.symbol.toLowerCase().contains(q) ||
            s.name.toLowerCase().contains(q))
          s,
    ];
    int rank(Stock s) => s.symbol.toLowerCase().startsWith(q) ? 0 : 1;
    matches.sort((a, b) => rank(a).compareTo(rank(b)));
    return matches;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stocks = context.select<MarketBloc, List<Stock>>(
      (bloc) => bloc.state.stocks,
    );
    final recent = context.watch<RecentlyViewedCubit>().state;
    final results = filter(stocks, _query.text);
    final watchlist = context.select<WatchlistBloc, Watchlist?>(
      (bloc) => bloc.state.selected,
    );
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            key: const ValueKey('search-field'),
            controller: _query,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search stocks',
              isDense: true,
              filled: true,
              fillColor: scheme.surfaceContainerHigh,
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _query.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => setState(_query.clear),
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          if (_query.text.isEmpty && recent.isNotEmpty) ...[
            _Label('Recent'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final symbol in recent)
                    ActionChip(
                      avatar: const Icon(Icons.history, size: 16),
                      label: Text(symbol),
                      onPressed: () =>
                          AppRouter.openOrderTicket(context, symbol),
                    ),
                ],
              ),
            ),
          ],
          _Label(
            _query.text.isEmpty
                ? 'All stocks'
                : '${results.length} '
                      '${results.length == 1 ? 'result' : 'results'}',
          ),
          if (results.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                'No stock matches "${_query.text.trim()}"',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: context.marketColors.textSecondary,
                ),
              ),
            ),
          for (final stock in results)
            LiveQuoteTile(
              key: ValueKey('result-${stock.symbol}'),
              symbol: stock.symbol,
              highlight: _query.text.trim(),
              onTap: () => AppRouter.openOrderTicket(context, stock.symbol),
              trailing: watchlist == null
                  ? null
                  : _WatchButton(watchlist: watchlist, symbol: stock.symbol),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: context.marketColors.textSecondary,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    ),
  );
}

/// Adds the stock to the selected watchlist, or shows it is already there.
class _WatchButton extends StatelessWidget {
  const _WatchButton({required this.watchlist, required this.symbol});

  final Watchlist watchlist;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final watched = watchlist.symbols.contains(symbol);
    return IconButton.filledTonal(
      key: ValueKey('watch-$symbol'),
      tooltip: watched
          ? 'In ${watchlist.name}'
          : 'Add $symbol to ${watchlist.name}',
      style: IconButton.styleFrom(
        backgroundColor: watched
            ? Colors.transparent
            : scheme.secondaryContainer,
      ),
      icon: Icon(watched ? Icons.check : Icons.add, size: 20),
      onPressed: watched
          ? null
          : () {
              context.read<WatchlistBloc>().add(
                WatchlistStockAdded(watchlistId: watchlist.id, symbol: symbol),
              );
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(content: Text('$symbol added to ${watchlist.name}')),
                );
            },
    );
  }
}
