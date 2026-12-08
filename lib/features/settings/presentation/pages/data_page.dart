import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../portfolio/presentation/bloc/portfolio_bloc.dart';
import '../../../watchlist/presentation/bloc/watchlist_bloc.dart';
import '../widgets/settings_widgets.dart';

/// Profile › Data: what is saved on this device, and the resets.
class DataPage extends StatelessWidget {
  const DataPage({super.key, this.actions = const []});

  /// Reset tiles, supplied by the router so this feature does not depend on
  /// the portfolio and watchlist presentation widgets.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final (holdings, orders) = context.select<PortfolioBloc, (int, int)>(
      (bloc) => (
        bloc.state.portfolio.holdings.length,
        bloc.state.portfolio.orders.length,
      ),
    );
    final watchlists = context.select<WatchlistBloc, int>(
      (bloc) => bloc.state.watchlists.length,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Data')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                children: [
                  _Count('Holdings', holdings),
                  _Count('Orders', orders),
                  _Count('Watchlists', watchlists),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              'Everything is saved on this device only.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.marketColors.textSecondary),
            ),
          ),
          const SettingsSectionHeader('Reset'),
          ...actions,
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.label, this.value);

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: AppTextStyles.numeric(theme.textTheme.headlineSmall!)
                .copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.marketColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
