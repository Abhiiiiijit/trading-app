import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/di/injection_container.dart';
import '../features/market/presentation/bloc/market_bloc.dart';
import '../features/market/presentation/cubit/recently_viewed_cubit.dart';
import '../features/portfolio/presentation/bloc/portfolio_bloc.dart';
import '../features/settings/domain/entities/appearance.dart';
import '../features/settings/presentation/cubit/debug_settings_cubit.dart';
import '../features/settings/presentation/cubit/preferences_cubit.dart';
import '../features/watchlist/presentation/bloc/watchlist_bloc.dart';
import 'home_shell.dart';
import 'navigation/home_tab_cubit.dart';
import 'theme/app_theme.dart';

class TradingApp extends StatelessWidget {
  const TradingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<MarketBloc>(
          lazy: false,
          create: (_) =>
              sl<MarketBloc>()..add(const MarketSubscriptionRequested()),
        ),
        BlocProvider<DebugSettingsCubit>(
          create: (_) => sl<DebugSettingsCubit>(),
        ),
        BlocProvider<WatchlistBloc>(create: (_) => sl<WatchlistBloc>()),
        BlocProvider<PortfolioBloc>(
          lazy: false,
          create: (_) => sl<PortfolioBloc>(),
        ),
        BlocProvider<HomeTabCubit>(create: (_) => HomeTabCubit()),
        BlocProvider<RecentlyViewedCubit>(create: (_) => RecentlyViewedCubit()),
        BlocProvider<PreferencesCubit>(create: (_) => sl<PreferencesCubit>()),
      ],
      child: Builder(
        builder: (context) {
          final showPerformanceOverlay = context
              .select<DebugSettingsCubit, bool>(
                (cubit) => cubit.state.showPerformanceOverlay,
              );
          final theme = context.select<PreferencesCubit, ThemePreference>(
            (cubit) => cubit.state.appearance.theme,
          );
          return MaterialApp(
            title: 'Candle',
            debugShowCheckedModeBanner: false,
            showPerformanceOverlay: showPerformanceOverlay,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: switch (theme) {
              ThemePreference.system => ThemeMode.system,
              ThemePreference.light => ThemeMode.light,
              ThemePreference.dark => ThemeMode.dark,
            },
            home: const HomeShell(),
          );
        },
      ),
    );
  }
}
