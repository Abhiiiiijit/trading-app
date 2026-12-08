import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets/section_scaffold.dart';

import '../../../../app/navigation/home_tab_cubit.dart';
import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../portfolio/domain/entities/order_side.dart';
import '../../domain/entities/holdings_sort.dart';
import '../bloc/holdings_bloc.dart';
import '../widgets/holding_tile.dart';
import '../widgets/holdings_sort_sheet.dart';
import '../widgets/holdings_summary_card.dart';

/// Positions with live P&L and portfolio totals.
///
/// The bloc lives only while this tab is visible, so a hidden Holdings tab
/// does no work on ticks.
class HoldingsPage extends StatelessWidget {
  const HoldingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<HoldingsBloc>(),
      child: const _HoldingsView(),
    );
  }
}

class _HoldingsView extends StatelessWidget {
  const _HoldingsView();

  @override
  Widget build(BuildContext context) {
    final isEmpty = context.select<HoldingsBloc, bool>(
      (bloc) => bloc.state.isEmpty,
    );
    return SectionScaffold(
      body: isEmpty
          ? EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No holdings yet',
              message:
                  'Buy a stock from Explore or a watchlist and it will show '
                  'up here with live P&L.',
              actionLabel: 'Explore stocks',
              onAction: () => context.read<HomeTabCubit>().showSection(
                StocksSection.explore,
              ),
            )
          : const _HoldingsList(),
    );
  }
}

class _HoldingsList extends StatelessWidget {
  const _HoldingsList();

  @override
  Widget build(BuildContext context) {
    // Rebuilds only when the display order changes, never on a plain tick.
    final order = context.select<HoldingsBloc, List<String>>(
      (bloc) => bloc.state.order,
    );
    return CustomScrollView(
      key: const PageStorageKey('holdings-list'),
      slivers: [
        const SliverToBoxAdapter(child: HoldingsSummaryCard()),
        const SliverToBoxAdapter(child: _SortBar()),
        SliverList.builder(
          itemCount: order.length,
          itemBuilder: (context, index) {
            final symbol = order[index];
            return HoldingTile(
              key: ValueKey(symbol),
              symbol: symbol,
              onTap: () => AppRouter.openOrderTicket(
                context,
                symbol,
                side: OrderSide.sell,
              ),
            );
          },
        ),
        const SliverSafeArea(
          top: false,
          sliver: SliverToBoxAdapter(child: SizedBox(height: 16)),
        ),
      ],
    );
  }
}

/// "3 holdings · P&L ↓" with the sort button, plus a re-sort chip when
/// live prices have moved rows out of order.
class _SortBar extends StatelessWidget {
  const _SortBar();

  @override
  Widget build(BuildContext context) {
    final (
      sort,
      count,
      stale,
    ) = context.select<HoldingsBloc, (HoldingsSort, int, bool)>(
      (bloc) =>
          (bloc.state.sort, bloc.state.order.length, bloc.state.isOrderStale),
    );
    final secondary = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.marketColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$count ${count == 1 ? 'holding' : 'holdings'} · '
              '${sort.field.label} ${sort.descending ? '↓' : '↑'}',
              semanticsLabel:
                  '$count ${count == 1 ? 'holding' : 'holdings'}, sorted by '
                  '${sort.field.label}, ${sortDirectionLabel(sort)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: secondary,
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: stale
                ? ActionChip(
                    key: const ValueKey('holdings-resort'),
                    avatar: const Icon(Icons.refresh, size: 16),
                    label: const Text('Re-sort'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => context.read<HoldingsBloc>().add(
                      const HoldingsResortRequested(),
                    ),
                  )
                : const SizedBox(height: 40),
          ),
          IconButton(
            key: const ValueKey('holdings-sort'),
            tooltip: 'Sort',
            icon: const Icon(Icons.sort),
            onPressed: () => _pickSort(context),
          ),
        ],
      ),
    );
  }
}

Future<void> _pickSort(BuildContext context) async {
  final bloc = context.read<HoldingsBloc>();
  final sort = await showHoldingsSortSheet(context, bloc.state.sort);
  if (sort != null) bloc.add(HoldingsSortChanged(sort));
}
