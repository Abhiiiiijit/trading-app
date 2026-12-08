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
import '../features/settings/presentation/pages/debug_settings_page.dart';
import '../features/watchlist/presentation/widgets/reset_watchlists_tile.dart';
import 'navigation/home_tab_cubit.dart';

/// Typed navigation helpers. Screens never build routes themselves.
abstract final class AppRouter {
  static Future<void> openDebugSettings(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const DebugSettingsPage(
          dataActions: [ResetPortfolioTile(), ResetWatchlistsTile()],
        ),
      ),
    );
  }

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

  /// Closes any pushed screens and switches to [tab].
  static void goToTab(BuildContext context, HomeTab tab) {
    context.read<HomeTabCubit>().select(tab);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}
