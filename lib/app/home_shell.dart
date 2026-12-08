import 'package:material_ui/material_ui.dart';

import '../features/market/presentation/pages/markets_page.dart';

/// Root screen. Hosts the top-level tabs.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) => const MarketsPage();
}
