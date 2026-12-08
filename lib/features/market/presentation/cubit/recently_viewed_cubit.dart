import 'package:bloc/bloc.dart';

/// Symbols whose ticket was opened most recently, newest first.
///
/// Kept in memory for the session only: it is a convenience on Explore, not
/// part of the saved portfolio.
class RecentlyViewedCubit extends Cubit<List<String>> {
  RecentlyViewedCubit() : super(const []);

  static const limit = 5;

  void viewed(String symbol) =>
      emit([symbol, ...state.where((s) => s != symbol)].take(limit).toList());
}
