import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/di/injection_container.dart';
import '../features/market/presentation/bloc/market_bloc.dart';
import '../features/portfolio/presentation/bloc/portfolio_bloc.dart';
import '../features/settings/presentation/cubit/debug_settings_cubit.dart';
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
      ],
      child: BlocSelector<DebugSettingsCubit, DebugSettingsState, bool>(
        selector: (state) => state.showPerformanceOverlay,
        builder: (context, showPerformanceOverlay) => MaterialApp(
          title: 'Trading App',
          debugShowCheckedModeBanner: false,
          showPerformanceOverlay: showPerformanceOverlay,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.dark,
          home: const HomeShell(),
        ),
      ),
    );
  }
}
