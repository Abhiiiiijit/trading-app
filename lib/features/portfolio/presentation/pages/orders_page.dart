import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets/section_scaffold.dart';

import '../../../../app/navigation/home_tab_cubit.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/money/money.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/widgets/change_text.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/stock_logo.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/portfolio.dart';
import '../bloc/portfolio_bloc.dart';
import '../widgets/order_side_chip.dart';

/// Order history, newest first, with the available balance on top.
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final portfolio = context.select<PortfolioBloc, Portfolio>(
      (bloc) => bloc.state.portfolio,
    );
    return SectionScaffold(
      body: Column(
        children: [
          _BalanceBar(balance: portfolio.balance),
          Expanded(
            child: portfolio.orders.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders yet',
                    message:
                        'Tap any stock in Explore or a watchlist to buy '
                        'or sell.',
                    actionLabel: 'Explore stocks',
                    onAction: () => context.read<HomeTabCubit>().showSection(
                      StocksSection.explore,
                    ),
                  )
                : ListView.builder(
                    key: const PageStorageKey('orders-list'),
                    itemCount: portfolio.orders.length,
                    itemBuilder: (context, index) =>
                        _OrderRow(order: portfolio.orders[index]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BalanceBar extends StatelessWidget {
  const _BalanceBar({required this.balance});

  final Money balance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Available cash',
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.marketColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            MoneyFormatter.format(balance),
            style: AppTextStyles.numeric(theme.textTheme.titleMedium!)
                .copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order});

  static final _time = DateFormat('dd MMM, HH:mm:ss');

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: context.marketColors.textSecondary,
    );
    final numeric = AppTextStyles.numeric(theme.textTheme.bodyMedium!);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StockLogo(order.symbol),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    OrderSideChip(order.side),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        order.symbol,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _time.format(order.placedAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: secondary,
                ),
                if (order.realizedPnl case final pnl?)
                  Row(
                    children: [
                      Text('Realised P&L ', style: secondary),
                      ChangeAmountText(pnl, withSymbol: true, style: secondary),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${MoneyFormatter.quantity(order.quantity)} @ '
                '${MoneyFormatter.price(order.price)}',
                style: numeric,
              ),
              Text(MoneyFormatter.format(order.value), style: secondary),
            ],
          ),
        ],
      ),
    );
  }
}
