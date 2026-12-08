import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/watchlist_bloc.dart';

/// Profile › Data action: restore the default watchlist.
class ResetWatchlistsTile extends StatelessWidget {
  const ResetWatchlistsTile({super.key});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.restart_alt),
      title: const Text('Reset watchlists to default'),
      subtitle: const Text('Deletes all your watchlists'),
      onTap: () async {
        final bloc = context.read<WatchlistBloc>();
        final messenger = ScaffoldMessenger.of(context);
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Reset watchlists?'),
            content: const Text(
              'All watchlists will be replaced by the default "My Watchlist".',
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
          bloc.add(const WatchlistsResetRequested());
          messenger.showSnackBar(
            const SnackBar(content: Text('Watchlists reset')),
          );
        }
      },
    );
  }
}
