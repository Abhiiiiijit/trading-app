import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../market/domain/entities/feed_status.dart';
import '../../../market/domain/usecases/market_usecases.dart';

final class DebugSettingsState extends Equatable {
  const DebugSettingsState({
    required this.ticksPerSecondPerStock,
    required this.isPaused,
    this.showPerformanceOverlay = false,
    this.error,
  });

  final double ticksPerSecondPerStock;
  final bool isPaused;
  final bool showPerformanceOverlay;
  final Failure? error;

  DebugSettingsState copyWith({
    FeedStatus? feed,
    bool? showPerformanceOverlay,
    Failure? error,
  }) {
    return DebugSettingsState(
      ticksPerSecondPerStock:
          feed?.ticksPerSecondPerStock ?? ticksPerSecondPerStock,
      isPaused: feed?.isPaused ?? isPaused,
      showPerformanceOverlay:
          showPerformanceOverlay ?? this.showPerformanceOverlay,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
    ticksPerSecondPerStock,
    isPaused,
    showPerformanceOverlay,
    error,
  ];
}

/// Runtime controls for the mock feed and rendering diagnostics.
class DebugSettingsCubit extends Cubit<DebugSettingsState> {
  DebugSettingsCubit({
    required GetFeedStatus getFeedStatus,
    required this._setTickRate,
    required this._setFeedPaused,
  }) : super(_initial(getFeedStatus));

  final SetTickRate _setTickRate;
  final SetFeedPaused _setFeedPaused;

  static DebugSettingsState _initial(GetFeedStatus getFeedStatus) {
    final status = getFeedStatus(noParams).valueOrNull!;
    return DebugSettingsState(
      ticksPerSecondPerStock: status.ticksPerSecondPerStock,
      isPaused: status.isPaused,
    );
  }

  void setTickRate(double ticksPerSecondPerStock) =>
      _apply(_setTickRate(ticksPerSecondPerStock));

  void setPaused(bool paused) => _apply(_setFeedPaused(paused));

  void setShowPerformanceOverlay(bool show) =>
      emit(state.copyWith(showPerformanceOverlay: show));

  void _apply(Result<FeedStatus> result) {
    switch (result) {
      case Success(:final value):
        emit(state.copyWith(feed: value));
      case Err(:final failure):
        emit(state.copyWith(error: failure));
    }
  }
}
