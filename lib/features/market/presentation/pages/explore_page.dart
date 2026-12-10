import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets/section_scaffold.dart';

import '../../../../app/navigation/home_tab_cubit.dart';
import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/widgets/glass.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/utils/stable_slots.dart';
import '../../../../core/widgets/change_text.dart';
import '../../../../core/widgets/stock_logo.dart';
import '../../../holdings/domain/entities/holdings_summary.dart';
import '../../../holdings/presentation/bloc/holdings_bloc.dart';
import '../../../settings/presentation/cubit/debug_settings_cubit.dart';
import '../../domain/entities/quote.dart';
import '../../domain/entities/stock.dart';
import '../bloc/market_bloc.dart';
import '../cubit/recently_viewed_cubit.dart';
import '../widgets/live_quote_tile.dart';

/// Stocks › Explore: recently viewed, top movers, your portfolio at a
/// glance, and every stock with its live price.
class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final isPaused = context.select<DebugSettingsCubit, bool>(
      (cubit) => cubit.state.isPaused,
    );
    final stocks = context.select<MarketBloc, List<Stock>>(
      (bloc) => bloc.state.stocks,
    );
    final recent = context.watch<RecentlyViewedCubit>().state;
    return SectionScaffold(
      body: CustomScrollView(
        key: const PageStorageKey('explore'),
        slivers: [
          if (isPaused)
            SliverToBoxAdapter(
              child: _PausedBanner(
                onResume: () =>
                    context.read<DebugSettingsCubit>().setPaused(false),
              ),
            ),
          if (recent.isNotEmpty) ...[
            const SliverToBoxAdapter(child: _Heading('Recently viewed')),
            SliverToBoxAdapter(child: _RecentlyViewed(symbols: recent)),
          ],
          const SliverToBoxAdapter(
            key: ValueKey('top-movers'),
            child: _TopMovers(),
          ),
          // Keyed so the bloc and the movers toggle survive "Recently
          // viewed" appearing above them.
          SliverToBoxAdapter(
            key: const ValueKey('portfolio'),
            child: BlocProvider(
              create: (_) => sl<HoldingsBloc>(),
              child: const _PortfolioCard(),
            ),
          ),
          const SliverToBoxAdapter(child: _Heading('All stocks')),
          SliverList.builder(
            itemCount: stocks.length,
            itemBuilder: (context, index) {
              final symbol = stocks[index].symbol;
              return LiveQuoteTile(
                key: ValueKey(symbol),
                symbol: symbol,
                onTap: () => AppRouter.openOrderTicket(context, symbol),
              );
            },
          ),
          const SliverSafeArea(
            top: false,
            sliver: SliverToBoxAdapter(child: SizedBox(height: 16)),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class _PausedBanner extends StatelessWidget {
  const _PausedBanner({required this.onResume});

  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Material(
        color: context.marketColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          dense: true,
          leading: Icon(
            Icons.pause_circle,
            color: context.marketColors.warning,
          ),
          title: const Text('Market feed paused'),
          trailing: TextButton(
            onPressed: onResume,
            child: const Text('Resume'),
          ),
        ),
      ),
    );
  }
}

class _RecentlyViewed extends StatelessWidget {
  const _RecentlyViewed({required this.symbols});

  final List<String> symbols;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: symbols.length,
        separatorBuilder: (_, _) => const SizedBox(width: 4),
        itemBuilder: (context, index) {
          final symbol = symbols[index];
          return InkWell(
            key: ValueKey('recent-$symbol'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => AppRouter.openOrderTicket(context, symbol),
            child: SizedBox(
              width: 72,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  StockLogo(symbol, size: 44),
                  const SizedBox(height: 6),
                  Text(
                    symbol,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  BlocSelector<MarketBloc, MarketState, Quote?>(
                    selector: (state) => state.quoteOf(symbol),
                    builder: (context, quote) => quote == null
                        ? const SizedBox.shrink()
                        : ChangePercentText(
                            quote.changePercent,
                            directionSign: quote.change.sign,
                            showArrow: false,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall,
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The four biggest gainers or losers of the day.
///
/// Cards keep their places as prices move: a card only changes when its
/// stock drops out of the top four, and the newcomer takes that same slot.
class _TopMovers extends StatefulWidget {
  const _TopMovers();

  @override
  State<_TopMovers> createState() => _TopMoversState();
}

class _TopMoversState extends State<_TopMovers> {
  bool _gainers = true;

  /// The symbols in the order they are shown.
  List<String> _slots = const [];

  static const _count = 4;

  void _showGainers(bool gainers) => setState(() {
    _gainers = gainers;
    _slots = const []; // a new list starts in rank order
  });

  /// The movers' symbols, joined so an unchanged ranking compares equal and
  /// a plain tick does not rebuild the grid (each card binds its own quote).
  String _ranking(MarketState state) {
    final moving = [
      for (final quote in state.quotes.values)
        if (_gainers ? quote.change.sign > 0 : quote.change.sign < 0) quote,
    ];
    moving.sort((a, b) {
      final byPercent = b.changePercent.compareTo(a.changePercent);
      return _gainers ? byPercent : -byPercent;
    });
    return moving.take(_count).map((q) => q.symbol).join(',');
  }

  @override
  Widget build(BuildContext context) {
    final ranking = context.select<MarketBloc, String>(
      (bloc) => _ranking(bloc.state),
    );
    final ranked = ranking.isEmpty ? const <String>[] : ranking.split(',');
    final symbols = _slots = stableSlots(_slots, ranked);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(
          'Top movers today',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MoverChip(
                key: const ValueKey('movers-gainers'),
                label: 'Gainers',
                selected: _gainers,
                color: context.marketColors.gain,
                onSelected: () => _showGainers(true),
              ),
              const SizedBox(width: 6),
              _MoverChip(
                key: const ValueKey('movers-losers'),
                label: 'Losers',
                selected: !_gainers,
                color: context.marketColors.loss,
                onSelected: () => _showGainers(false),
              ),
            ],
          ),
        ),
        if (symbols.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              _gainers
                  ? 'No stock is up on the day yet.'
                  : 'No stock is down on the day yet.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.marketColors.textSecondary),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              primary: false,
              padding: EdgeInsets.zero,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.75,
              children: [
                for (final s in symbols)
                  _MoverCard(key: ValueKey('mover-card-$s'), symbol: s),
              ],
            ),
          ),
      ],
    );
  }
}

class _MoverCard extends StatelessWidget {
  const _MoverCard({super.key, required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = context.select<MarketBloc, String?>(
      (bloc) => bloc.state.stockOf(symbol)?.name,
    );
    return RepaintBoundary(
      child: Glass(
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: ValueKey('mover-$symbol'),
          onTap: () => AppRouter.openOrderTicket(context, symbol),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: BlocSelector<MarketBloc, MarketState, Quote?>(
              selector: (state) => state.quoteOf(symbol),
              builder: (context, quote) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StockLogo(symbol, size: 28),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          name ?? symbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (quote != null) ...[
                    Text(
                      MoneyFormatter.format(quote.lastPrice),
                      style: AppTextStyles.numeric(theme.textTheme.titleSmall!)
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                    ChangePercentText(
                      quote.changePercent,
                      directionSign: quote.change.sign,
                      textAlign: TextAlign.start,
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PortfolioCard extends StatelessWidget {
  const _PortfolioCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.marketColors;
    final summary = context.select<HoldingsBloc, HoldingsSummary>(
      (bloc) => bloc.state.view.summary,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Glass(
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          key: const ValueKey('portfolio-card'),
          onTap: () =>
              context.read<HomeTabCubit>().showSection(StocksSection.holdings),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your portfolio',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (summary.isEmpty)
                        Text(
                          'No holdings yet. Tap a stock to buy.',
                          style: theme.textTheme.titleSmall,
                        )
                      else ...[
                        Text(
                          MoneyFormatter.format(summary.currentValue),
                          style: AppTextStyles.numeric(
                            theme.textTheme.titleLarge!,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        Wrap(
                          spacing: 6,
                          children: [
                            ChangeAmountText(
                              summary.pnl,
                              withSymbol: true,
                              style: theme.textTheme.bodySmall,
                            ),
                            ChangePercentText(
                              summary.pnlPercent,
                              directionSign: summary.pnl.sign,
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              'total P&L',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gainers/Losers toggle chip: outlined, no tick, and tinted with the
/// price-direction colour when selected.
class _MoverChip extends StatelessWidget {
  const _MoverChip({
    super.key,
    required this.label,
    required this.selected,
    required this.color,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      backgroundColor: Colors.transparent,
      selectedColor: color.withValues(alpha: 0.1),
      side: BorderSide(color: selected ? color : scheme.outlineVariant),
      labelStyle: TextStyle(
        color: selected ? color : scheme.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      onSelected: (_) => onSelected(),
    );
  }
}
