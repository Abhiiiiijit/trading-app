import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/candle_mark.dart';
import '../features/holdings/presentation/pages/holdings_page.dart';
import '../features/market/presentation/pages/explore_page.dart';
import '../features/market/presentation/widgets/ticker_strip.dart';
import '../features/portfolio/presentation/pages/orders_page.dart';
import '../features/watchlist/presentation/pages/watchlist_page.dart';
import 'navigation/home_tab_cubit.dart';
import 'router.dart';
import 'widgets/glass.dart';

/// The Stocks tab: header and ticker strip that scroll away, sticky section
/// tabs, and the selected section below.
///
/// Only the visible section is built, so hidden sections do no work on
/// ticks; a section shown again reads the current prices immediately.
class StocksScreen extends StatelessWidget {
  const StocksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final section = context.select<HomeTabCubit, StocksSection>(
      (cubit) => cubit.state.section,
    );
    return GlassBackground(
      child: SafeArea(
        bottom: false,
        child: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            const SliverToBoxAdapter(child: _Header()),
            const SliverToBoxAdapter(child: TickerStrip()),
            SliverPersistentHeader(
              pinned: true,
              delegate: _SectionTabsDelegate(section),
            ),
          ],
          // Each section gets its own ScaffoldMessenger so its SnackBars are
          // laid out by the section's Scaffold (above its FAB, not over it).
          body: ScaffoldMessenger(
            key: ValueKey(section),
            child: switch (section) {
              StocksSection.explore => const ExplorePage(),
              StocksSection.watchlists => const WatchlistPage(),
              StocksSection.holdings => const HoldingsPage(),
              StocksSection.orders => const OrdersPage(),
            },
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      child: Row(
        children: [
          const CandleMark(),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                'Stocks',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('open-search'),
            tooltip: 'Search stocks',
            icon: const Icon(Icons.search),
            onPressed: () => AppRouter.openSearch(context),
          ),
        ],
      ),
    );
  }
}

class _SectionTabsDelegate extends SliverPersistentHeaderDelegate {
  _SectionTabsDelegate(this.selected);

  final StocksSection selected;

  static const _height = 48.0;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  bool shouldRebuild(_SectionTabsDelegate old) => old.selected != selected;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SizedBox.expand(
      child: Glass(
        border: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final section in StocksSection.values)
                Expanded(
                  child: _SectionTab(
                    section: section,
                    selected: section == selected,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTab extends StatelessWidget {
  const _SectionTab({required this.section, required this.selected});

  final StocksSection section;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        key: ValueKey('section-${section.name}'),
        onTap: () => context.read<HomeTabCubit>().showSection(section),
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            alignment: Alignment.center,
            children: [
              Text(
                section.label,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              // A bar that spans most of the tab and sits on the divider,
              // so it never touches the label.
              Positioned(
                bottom: 0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  width: selected ? constraints.maxWidth * 0.76 : 0,
                  height: 3,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(3),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
