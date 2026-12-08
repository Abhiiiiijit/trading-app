import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../market/domain/market_config.dart';
import '../../../market/presentation/bloc/market_bloc.dart';
import '../cubit/debug_settings_cubit.dart';

/// Debug controls: feed tick rate, pause, performance overlay and data resets.
class DebugSettingsPage extends StatelessWidget {
  const DebugSettingsPage({super.key, this.dataActions = const []});

  /// Extra tiles for the "Data" section (reset portfolio, reset watchlists…).
  final List<Widget> dataActions;

  static const _presets = MarketConfig.tickRatePresets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.marketColors;
    return Scaffold(
      appBar: AppBar(title: const Text('Debug settings')),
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
              _SectionHeader('Market feed'),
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
              if (dataActions.isNotEmpty) ...[
                _SectionHeader('Data'),
                ...dataActions,
              ],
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: Theme.of(context).colorScheme.primary,
        letterSpacing: 0.8,
      ),
    ),
  );
}
