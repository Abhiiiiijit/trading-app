import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../widgets/settings_widgets.dart';

/// Profile › About: version, how the app works, and credits.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const version = '1.0.0';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: context.marketColors.textSecondary,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const SizedBox(height: 16),
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.trending_up,
                size: 40,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'Stocks',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Center(child: Text('Version $version', style: secondary)),
          const SettingsSectionHeader('How it works'),
          const ListTile(
            leading: Icon(Icons.sensors),
            title: Text('Simulated prices'),
            subtitle: Text(
              'A local feed moves ten NSE stocks around their previous '
              'close. No real market data, no network.',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.account_balance_wallet_outlined),
            title: Text('Paper money'),
            subtitle: Text(
              'You start with ₹10,00,000. Orders fill instantly at the live '
              'price; amounts are kept as exact paise.',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.save_outlined),
            title: Text('Saved on device'),
            subtitle: Text('Watchlists, holdings and orders survive restarts.'),
          ),
          const SettingsSectionHeader('Credits'),
          const ListTile(
            title: Text('Stock logos'),
            subtitle: Text(
              'Simple Icons (CC0) and vector marks of SBI and ITC. Logos are '
              'trademarks of their companies, shown only to identify them.',
            ),
          ),
          const ListTile(
            title: Text('Font'),
            subtitle: Text('Plus Jakarta Sans, SIL Open Font License 1.1'),
          ),
          ListTile(
            title: const Text('Open-source licences'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Stocks',
              applicationVersion: version,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              'For learning only. Not investment advice; no real orders '
              'are placed.',
              style: secondary,
            ),
          ),
        ],
      ),
    );
  }
}
