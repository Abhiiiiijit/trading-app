import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/navigation/home_tab_cubit.dart';
import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/widgets/glass.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/money/money.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../holdings/domain/entities/holdings_summary.dart';
import '../../../holdings/presentation/bloc/holdings_bloc.dart';
import '../../../portfolio/presentation/bloc/portfolio_bloc.dart';
import '../../domain/entities/user_profile.dart';
import '../cubit/preferences_cubit.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/settings_widgets.dart';

/// The Profile tab: who you are, what your account is worth, and settings.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          key: const PageStorageKey('profile'),
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 16,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Semantics(
                header: true,
                child: Text(
                  'Profile',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const _ProfileHeader(),
            BlocProvider(
              create: (_) => sl<HoldingsBloc>(),
              child: const _AccountValueCard(),
            ),
            const SettingsSectionHeader('Settings'),
            SettingsNavTile(
              icon: Icons.palette_outlined,
              title: 'Appearance',
              subtitle: 'Light or Dark, font and numbers',
              onTap: () => AppRouter.openAppearance(context),
            ),
            SettingsNavTile(
              icon: Icons.sensors,
              title: 'Market feed',
              subtitle: 'Simulator speed, pause and overlay',
              onTap: () => AppRouter.openMarketFeed(context),
            ),
            SettingsNavTile(
              icon: Icons.storage_outlined,
              title: 'Data',
              subtitle: 'Reset portfolio or watchlists',
              onTap: () => AppRouter.openData(context),
            ),
            SettingsNavTile(
              icon: Icons.info_outline,
              title: 'About',
              subtitle: 'Version, how it works and credits',
              onTap: () => AppRouter.openAbout(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = context.select<PreferencesCubit, UserProfile>(
      (cubit) => cubit.state.profile,
    );
    return ListTile(
      key: const ValueKey('edit-profile'),
      onTap: () => AppRouter.openEditProfile(context),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: ProfileAvatar(
        initials: profile.initials,
        colorIndex: profile.avatarColor,
        size: 52,
      ),
      title: Text(
        profile.displayName,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: const Text('Paper trading account · Edit profile'),
      trailing: const Icon(Icons.chevron_right),
    );
  }
}

class _AccountValueCard extends StatelessWidget {
  const _AccountValueCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.marketColors;
    final summary = context.select<HoldingsBloc, HoldingsSummary>(
      (bloc) => bloc.state.view.summary,
    );
    final (balance, orders) = context.select<PortfolioBloc, (Money, int)>(
      (bloc) =>
          (bloc.state.portfolio.balance, bloc.state.portfolio.orders.length),
    );
    final holdings = summary.holdingsCount;
    void open(StocksSection section) =>
        context.read<HomeTabCubit>().showSection(section);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Glass(
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Account value',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                MoneyFormatter.format(summary.currentValue + balance),
                key: const ValueKey('account-value'),
                style: AppTextStyles.numeric(theme.textTheme.headlineSmall!)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                'Cash ${MoneyFormatter.format(balance)} · Holdings '
                '${MoneyFormatter.format(summary.currentValue)}',
                style: AppTextStyles.numeric(theme.textTheme.bodySmall!)
                    .copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => open(StocksSection.holdings),
                      child: Text(
                        '$holdings ${holdings == 1 ? 'holding' : 'holdings'}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => open(StocksSection.orders),
                      child: Text(
                        '$orders ${orders == 1 ? 'order' : 'orders'}',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
