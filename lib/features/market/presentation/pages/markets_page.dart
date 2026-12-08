import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../settings/presentation/cubit/debug_settings_cubit.dart';
import '../../domain/entities/stock.dart';
import '../bloc/market_bloc.dart';
import '../widgets/live_indicator.dart';
import '../widgets/live_quote_tile.dart';

/// Feature 2: live overview of all tradable stocks.
class MarketsPage extends StatelessWidget {
  const MarketsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isPaused = context.select<DebugSettingsCubit, bool>(
      (cubit) => cubit.state.isPaused,
    );
    final stocks = context.select<MarketBloc, List<Stock>>(
      (bloc) => bloc.state.stocks,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Markets'),
        actions: [
          LiveIndicator(isPaused: isPaused),
          IconButton(
            tooltip: 'Debug settings',
            icon: const Icon(Icons.tune),
            onPressed: () => AppRouter.openDebugSettings(context),
          ),
        ],
      ),
      body: Column(
        children: [
          if (isPaused)
            _PausedBanner(
              onResume: () =>
                  context.read<DebugSettingsCubit>().setPaused(false),
            ),
          const QuoteHeader(),
          const Divider(),
          Expanded(
            child: ListView.separated(
              key: const PageStorageKey('markets-list'),
              itemCount: stocks.length,
              separatorBuilder: (_, _) => const Divider(indent: 16),
              itemBuilder: (context, index) {
                final symbol = stocks[index].symbol;
                return LiveQuoteTile(
                  key: ValueKey(symbol),
                  symbol: symbol,
                  onTap: () => AppRouter.openOrderTicket(context, symbol),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PausedBanner extends StatelessWidget {
  const _PausedBanner({required this.onResume});

  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.marketColors.surfaceElevated,
      child: ListTile(
        dense: true,
        leading: Icon(Icons.pause_circle, color: context.marketColors.warning),
        title: const Text('Market feed paused'),
        trailing: TextButton(onPressed: onResume, child: const Text('Resume')),
      ),
    );
  }
}
