import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../market/presentation/widgets/live_quote_tile.dart';
import '../../domain/entities/watchlist.dart';
import '../bloc/watchlist_bloc.dart';
import '../widgets/stock_picker_sheet.dart';
import '../widgets/watchlist_name_dialog.dart';
import '../widgets/watchlist_selector.dart';

/// Feature 1: multiple watchlists with live prices.
class WatchlistPage extends StatelessWidget {
  const WatchlistPage({super.key});

  static const _dragHandleWidth = 32.0;

  @override
  Widget build(BuildContext context) {
    return BlocListener<WatchlistBloc, WatchlistState>(
      listenWhen: (previous, current) =>
          current.message != null && previous.message != current.message,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(state.message!.text))),
      child: BlocBuilder<WatchlistBloc, WatchlistState>(
        buildWhen: (previous, current) =>
            previous.watchlists != current.watchlists ||
            previous.selectedId != current.selectedId,
        builder: (context, state) {
          final selected = state.selected;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Watchlists'),
              actions: [
                if (selected != null) _WatchlistMenu(watchlist: selected),
              ],
            ),
            floatingActionButton: selected == null || selected.isEmpty
                ? null
                : FloatingActionButton.extended(
                    onPressed: () => showStockPickerSheet(context, selected.id),
                    icon: const Icon(Icons.add),
                    label: const Text('Add stocks'),
                  ),
            body: Column(
              children: [
                WatchlistSelector(
                  watchlists: state.watchlists,
                  selectedId: state.selectedId,
                  onSelected: (id) =>
                      context.read<WatchlistBloc>().add(WatchlistSelected(id)),
                  onCreate: () => _create(context),
                ),
                const Divider(),
                Expanded(child: _body(context, selected)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, Watchlist? selected) {
    if (selected == null) {
      return EmptyState(
        icon: Icons.playlist_add,
        title: 'Create your first watchlist',
        message: 'Group the stocks you follow and watch their prices live.',
        actionLabel: 'Create watchlist',
        onAction: () => _create(context),
      );
    }
    if (selected.isEmpty) {
      return EmptyState(
        icon: Icons.add_chart,
        title: 'No stocks in "${selected.name}" yet',
        message: 'Add stocks to see their live prices here.',
        actionLabel: 'Add stocks',
        onAction: () => showStockPickerSheet(context, selected.id),
      );
    }
    return Column(
      children: [
        const QuoteHeader(leadingWidth: _dragHandleWidth - 12),
        const Divider(),
        Expanded(child: _StockList(watchlist: selected)),
      ],
    );
  }

  static Future<void> _create(BuildContext context) async {
    final bloc = context.read<WatchlistBloc>();
    final name = await showWatchlistNameDialog(
      context,
      title: 'New watchlist',
      confirmLabel: 'Create',
      validate: bloc.validateName,
    );
    if (name != null) bloc.add(WatchlistCreated(name));
  }
}

enum _MenuAction { rename, delete }

class _WatchlistMenu extends StatelessWidget {
  const _WatchlistMenu({required this.watchlist});

  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_MenuAction>(
      tooltip: 'Watchlist options',
      onSelected: (action) => switch (action) {
        _MenuAction.rename => _rename(context),
        _MenuAction.delete => _delete(context),
      },
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: _MenuAction.rename,
          child: ListTile(leading: Icon(Icons.edit), title: Text('Rename')),
        ),
        PopupMenuItem(
          value: _MenuAction.delete,
          child: ListTile(
            leading: Icon(Icons.delete_outline),
            title: Text('Delete'),
          ),
        ),
      ],
    );
  }

  Future<void> _rename(BuildContext context) async {
    final bloc = context.read<WatchlistBloc>();
    final name = await showWatchlistNameDialog(
      context,
      title: 'Rename watchlist',
      confirmLabel: 'Save',
      initialName: watchlist.name,
      validate: (name) => bloc.validateName(name, excludingId: watchlist.id),
    );
    if (name != null) {
      bloc.add(WatchlistRenamed(watchlistId: watchlist.id, name: name));
    }
  }

  Future<void> _delete(BuildContext context) async {
    final bloc = context.read<WatchlistBloc>();
    final confirmed = await confirmDeleteWatchlist(
      context,
      name: watchlist.name,
      stockCount: watchlist.symbols.length,
    );
    if (confirmed) bloc.add(WatchlistDeleted(watchlist.id));
  }
}

/// Drag to reorder (handle), swipe left to remove (with undo), tap to trade.
///
/// Each row is keyed and bound by symbol, so after a reorder every row keeps
/// receiving ticks for its own stock; a removed row's subscription is
/// disposed with it.
class _StockList extends StatelessWidget {
  const _StockList({required this.watchlist});

  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    final colors = context.marketColors;
    return ReorderableListView.builder(
      key: PageStorageKey('watchlist-${watchlist.id}'),
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: watchlist.symbols.length,
      proxyDecorator: (child, _, _) =>
          Material(elevation: 6, color: colors.surfaceElevated, child: child),
      // onReorderItem already reports the final index of the moved item.
      onReorderItem: (from, target) {
        if (target == from) return;
        context.read<WatchlistBloc>().add(
          WatchlistStocksReordered(
            watchlistId: watchlist.id,
            from: from,
            to: target,
          ),
        );
      },
      itemBuilder: (context, index) {
        final symbol = watchlist.symbols[index];
        return Dismissible(
          key: ValueKey('${watchlist.id}/$symbol'),
          direction: DismissDirection.endToStart,
          background: Container(
            color: colors.sell.withValues(alpha: 0.85),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Remove', style: TextStyle(color: Colors.white)),
                SizedBox(width: 8),
                Icon(Icons.delete_outline, color: Colors.white),
              ],
            ),
          ),
          onDismissed: (_) => _remove(context, symbol, index),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LiveQuoteTile(
                symbol: symbol,
                onTap: () => AppRouter.openOrderTicket(context, symbol),
                leading: ReorderableDragStartListener(
                  index: index,
                  child: SizedBox(
                    width: WatchlistPage._dragHandleWidth,
                    height: 40,
                    child: Icon(
                      Icons.drag_indicator,
                      semanticLabel: 'Reorder $symbol',
                      color: colors.textDisabled,
                    ),
                  ),
                ),
              ),
              const Divider(indent: 16),
            ],
          ),
        );
      },
    );
  }

  void _remove(BuildContext context, String symbol, int index) {
    final bloc = context.read<WatchlistBloc>()
      ..add(WatchlistStockRemoved(watchlistId: watchlist.id, symbol: symbol));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$symbol removed from ${watchlist.name}'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () => bloc.add(
              WatchlistStockAdded(
                watchlistId: watchlist.id,
                symbol: symbol,
                index: index,
              ),
            ),
          ),
        ),
      );
  }
}
