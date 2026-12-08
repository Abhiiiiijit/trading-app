import 'package:bloc/bloc.dart';

/// Top-level tabs of the home shell.
enum HomeTab { markets, watchlists, holdings, orders }

class HomeTabCubit extends Cubit<HomeTab> {
  HomeTabCubit() : super(HomeTab.markets);

  void select(HomeTab tab) => emit(tab);
}
