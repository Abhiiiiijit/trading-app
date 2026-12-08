import 'package:equatable/equatable.dart';

/// Current configuration of the market-data feed.
final class FeedStatus extends Equatable {
  const FeedStatus({
    required this.ticksPerSecondPerStock,
    required this.isPaused,
  });

  final double ticksPerSecondPerStock;
  final bool isPaused;

  @override
  List<Object?> get props => [ticksPerSecondPerStock, isPaused];
}
