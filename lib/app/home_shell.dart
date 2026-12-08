import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../features/settings/presentation/pages/profile_page.dart';
import 'navigation/home_tab_cubit.dart';
import 'stocks_screen.dart';
import 'widgets/floating_nav_bar.dart';

/// Root screen: the Stocks and Profile tabs behind a floating bottom bar.
///
/// Content scrolls underneath the bar; scrollables pick up its height from
/// the bottom padding Scaffold adds when [Scaffold.extendBody] is set.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final tab = context.select<HomeTabCubit, HomeTab>((c) => c.state.tab);
    return Scaffold(
      extendBody: true,
      body: switch (tab) {
        HomeTab.stocks => const StocksScreen(),
        HomeTab.profile => const ProfilePage(),
      },
      bottomNavigationBar: FloatingNavBar(
        selected: tab,
        onSelected: context.read<HomeTabCubit>().selectTab,
      ),
    );
  }
}
