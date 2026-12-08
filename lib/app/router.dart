import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/di/injection_container.dart';
import '../core/result/result.dart';
import '../features/market/domain/usecases/market_usecases.dart';
import '../features/order_ticket/presentation/cubit/order_ticket_cubit.dart';
import '../features/order_ticket/presentation/pages/order_confirmation_page.dart';
import '../features/order_ticket/presentation/pages/order_ticket_page.dart';
import '../features/portfolio/domain/entities/order.dart';
import '../features/portfolio/domain/entities/order_side.dart';
import '../features/portfolio/presentation/widgets/reset_portfolio_tile.dart';
import '../features/market/presentation/cubit/recently_viewed_cubit.dart';
import '../features/market/presentation/pages/search_page.dart';
import '../features/settings/presentation/pages/about_page.dart';
import '../features/settings/presentation/pages/appearance_page.dart';
import '../features/settings/presentation/pages/data_page.dart';
import '../features/settings/presentation/pages/edit_profile_page.dart';
import '../features/settings/presentation/pages/market_feed_page.dart';
import '../features/watchlist/presentation/widgets/reset_watchlists_tile.dart';
import 'navigation/home_tab_cubit.dart';

/// Typed navigation helpers. Screens never build routes themselves.
abstract final class AppRouter {
  static Future<void> _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  /// Searches stocks by symbol or name.
  static Future<void> openSearch(BuildContext context) =>
      _push(context, const SearchPage());

  static Future<void> openEditProfile(BuildContext context) =>
      _push(context, const EditProfilePage());

  static Future<void> openAppearance(BuildContext context) =>
      _push(context, const AppearancePage());

  /// The market simulator's speed, pause and performance overlay.
  static Future<void> openMarketFeed(BuildContext context) =>
      _push(context, const MarketFeedPage());

  /// Counts of saved data and the reset actions.
  static Future<void> openData(BuildContext context) => _push(
    context,
    const DataPage(actions: [ResetPortfolioTile(), ResetWatchlistsTile()]),
  );

  static Future<void> openAbout(BuildContext context) =>
      _push(context, const AboutPage());

  /// Opens the Buy/Sell ticket pre-filled with [symbol].
  static Future<void> openOrderTicket(
    BuildContext context,
    String symbol, {
    OrderSide side = OrderSide.buy,
  }) async {
    switch (sl<GetStock>()(symbol)) {
      case Err(:final failure):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(failure.message)));
      case Success(value: final stock):
        context.read<RecentlyViewedCubit>().viewed(symbol);
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => BlocProvider(
              create: (_) => sl<OrderTicketCubit>(param1: stock, param2: side),
              child: const OrderTicketPage(),
            ),
          ),
        );
    }
  }

  /// Replaces the ticket with the confirmation for [order].
  static Future<void> showOrderConfirmation(BuildContext context, Order order) {
    return Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OrderConfirmationPage(order: order),
      ),
    );
  }

  /// Closes any pushed screens and shows [section] of the Stocks tab.
  static void goToSection(BuildContext context, StocksSection section) {
    context.read<HomeTabCubit>().showSection(section);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}
