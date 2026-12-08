import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

/// Destinations of the floating bottom bar.
enum HomeTab { stocks, profile }

/// Sections of the Stocks screen, switched by its sticky tabs.
enum StocksSection {
  explore('Explore'),
  watchlists('Watchlists'),
  holdings('Holdings'),
  orders('Orders');

  const StocksSection(this.label);

  final String label;
}

final class HomeNavState extends Equatable {
  const HomeNavState({
    this.tab = HomeTab.stocks,
    this.section = StocksSection.explore,
  });

  final HomeTab tab;

  /// The Stocks section, remembered while Profile is open.
  final StocksSection section;

  @override
  List<Object?> get props => [tab, section];
}

class HomeTabCubit extends Cubit<HomeNavState> {
  HomeTabCubit() : super(const HomeNavState());

  void selectTab(HomeTab tab) =>
      emit(HomeNavState(tab: tab, section: state.section));

  /// Opens the Stocks tab on [section].
  void showSection(StocksSection section) =>
      emit(HomeNavState(section: section));
}
