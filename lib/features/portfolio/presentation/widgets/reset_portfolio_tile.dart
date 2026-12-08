import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money_formatter.dart';
import '../../domain/entities/portfolio.dart';
import '../bloc/portfolio_bloc.dart';

/// Profile › Data action: restore the starting wallet, clear everything else.
class ResetPortfolioTile extends StatelessWidget {
  const ResetPortfolioTile({super.key});

  @override
  Widget build(BuildContext context) {
    final initial = MoneyFormatter.format(Portfolio.initialBalance);
    return ListTile(
      leading: const Icon(Icons.account_balance_wallet_outlined),
      title: const Text('Reset portfolio'),
      subtitle: Text('Balance $initial, no holdings, no orders'),
      onTap: () async {
        final bloc = context.read<PortfolioBloc>();
        final messenger = ScaffoldMessenger.of(context);
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Reset portfolio?'),
            content: Text(
              'Your balance goes back to $initial and all holdings and '
              'orders are deleted.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Reset'),
              ),
            ],
          ),
        );
        if (confirmed ?? false) {
          bloc.add(const PortfolioResetRequested());
          messenger.showSnackBar(
            const SnackBar(content: Text('Portfolio reset')),
          );
        }
      },
    );
  }
}
