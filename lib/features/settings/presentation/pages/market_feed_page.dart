import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../market/domain/market_config.dart';
import '../../../market/presentation/bloc/market_bloc.dart';
import '../cubit/debug_settings_cubit.dart';
import '../widgets/settings_widgets.dart';

/// Profile › Market feed: the simulator's tick rate, pause and the
/// performance overlay.
class MarketFeedPage extends StatelessWidget {
  const MarketFeedPage({super.key});

  static const _presets = MarketConfig.tickRatePresets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.marketColors;
    return Scaffold(
      appBar: AppBar(title: const Text('Market feed')),
      body: BlocBuilder<DebugSettingsCubit, DebugSettingsState>(
        builder: (context, state) {
          final cubit = context.read<DebugSettingsCubit>();
          final presetIndex = _nearestPreset(state.ticksPerSecondPerStock);
          final stockCount = context.select<MarketBloc, int>(
            (bloc) => bloc.state.stocks.length,
          );
          final measured = context.select<MarketBloc, int>(
            (bloc) => bloc.state.measuredTicksPerSecond,
          );
          final overall = state.ticksPerSecondPerStock * stockCount;
          return ListView(
            children: [
              _StatusCard(
                paused: state.isPaused,
                measured: measured,
                stockCount: stockCount,
              ),
              const SettingsSectionHeader('Simulator'),
              ListTile(
                title: const Text('Ticks / sec per stock'),
                trailing: Text(
                  _label(state.ticksPerSecondPerStock),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Slider(
                  value: presetIndex.toDouble(),
                  max: (_presets.length - 1).toDouble(),
                  divisions: _presets.length - 1,
                  label: _label(_presets[presetIndex]),
                  onChanged: (v) => cubit.setTickRate(_presets[v.round()]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  '≈ ${overall.round()} ticks/sec overall · measured '
                  '${state.isPaused ? 0 : measured}'
                  '${state.ticksPerSecondPerStock >= 5 ? ' · stress level' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                title: const Text('Pause feed'),
                value: state.isPaused,
                onChanged: cubit.setPaused,
              ),
              SwitchListTile(
                title: const Text('Performance overlay'),
                subtitle: const Text('Shows UI and raster frame timings'),
                value: state.showPerformanceOverlay,
                onChanged: cubit.setShowPerformanceOverlay,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                child: Text(
                  'Prices come from a local simulator: a random walk around '
                  "each stock's previous close. No real market data is used.",
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static int _nearestPreset(double rate) {
    var best = 0;
    for (var i = 1; i < _presets.length; i++) {
      if ((_presets[i] - rate).abs() < (_presets[best] - rate).abs()) best = i;
    }
    return best;
  }

  static String _label(double rate) =>
      rate == rate.roundToDouble() ? rate.toInt().toString() : rate.toString();
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.paused,
    required this.measured,
    required this.stockCount,
  });

  final bool paused;
  final int measured;
  final int stockCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.marketColors;
    final color = paused ? colors.warning : colors.live;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              paused ? Icons.pause_circle : Icons.sensors,
              color: color,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    paused ? 'Feed paused' : 'Feed live',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    paused
                        ? 'Prices are frozen until you resume'
                        : '$stockCount stocks · $measured ticks in the last second',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
