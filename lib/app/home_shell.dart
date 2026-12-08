import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../features/holdings/presentation/pages/holdings_page.dart';
import '../features/market/presentation/pages/markets_page.dart';
import '../features/portfolio/presentation/pages/orders_page.dart';
import '../features/watchlist/presentation/pages/watchlist_page.dart';
import 'navigation/home_tab_cubit.dart';

/// Root screen with bottom navigation between the top-level tabs.
///
/// Only the visible tab is built, so hidden tabs do no work on each tick;
/// when a tab is shown again it reads the current prices immediately.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final tab = context.watch<HomeTabCubit>().state;
    return Scaffold(
      // Each tab gets its own ScaffoldMessenger so its SnackBars are laid out
      // by the tab's Scaffold (moving its FAB up instead of covering it).
      body: ScaffoldMessenger(
        key: ValueKey(tab),
        child: switch (tab) {
          HomeTab.markets => const MarketsPage(),
          HomeTab.watchlists => const WatchlistPage(),
          HomeTab.holdings => const HoldingsPage(),
          HomeTab.orders => const OrdersPage(),
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab.index,
        onDestinationSelected: (index) =>
            context.read<HomeTabCubit>().select(HomeTab.values[index]),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.show_chart), label: 'Markets'),
          NavigationDestination(
            icon: Icon(Icons.bookmarks_outlined),
            selectedIcon: Icon(Icons.bookmarks),
            label: 'Watchlists',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Holdings',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
        ],
      ),
    );
  }
}
