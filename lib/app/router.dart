import 'package:material_ui/material_ui.dart';

import '../features/settings/presentation/pages/debug_settings_page.dart';
import '../features/watchlist/presentation/widgets/reset_watchlists_tile.dart';

/// Typed navigation helpers. Screens never build routes themselves.
abstract final class AppRouter {
  static Future<void> openDebugSettings(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            const DebugSettingsPage(dataActions: [ResetWatchlistsTile()]),
      ),
    );
  }

  /// Opens the Buy/Sell ticket for [symbol]. Implemented with Feature 3.
  static Future<void> openOrderTicket(
    BuildContext context,
    String symbol,
  ) async {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Trading $symbol is coming soon')));
  }
}
