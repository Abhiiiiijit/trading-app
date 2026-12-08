import 'package:material_ui/material_ui.dart';

import '../../domain/entities/watchlist.dart';

/// Horizontally scrolling chips to switch watchlists, plus "New".
class WatchlistSelector extends StatelessWidget {
  const WatchlistSelector({
    super.key,
    required this.watchlists,
    required this.selectedId,
    required this.onSelected,
    required this.onCreate,
    this.trailing,
  });

  final List<Watchlist> watchlists;
  final String? selectedId;
  final ValueChanged<String> onSelected;
  final VoidCallback onCreate;

  /// Pinned after the chips (the selected watchlist's menu).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final chips = SizedBox(
      height: 52,
      child: ListView(
        key: const PageStorageKey('watchlist-chips'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          for (final watchlist in watchlists)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: ValueKey('chip-${watchlist.id}'),
                label: Text(watchlist.name),
                showCheckmark: true,
                selected: watchlist.id == selectedId,
                onSelected: (_) => onSelected(watchlist.id),
              ),
            ),
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: const Text('New'),
            tooltip: 'Create watchlist',
            onPressed: onCreate,
          ),
        ],
      ),
    );
    if (trailing == null) return chips;
    return Row(
      children: [
        Expanded(child: chips),
        trailing!,
      ],
    );
  }
}
