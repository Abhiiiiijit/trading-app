import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../domain/entities/appearance.dart';
import '../cubit/preferences_cubit.dart';
import '../widgets/settings_widgets.dart';

/// Profile › Appearance: Light or Dark, the glass effect, and type.
class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final appearance = context.select<PreferencesCubit, Appearance>(
      (cubit) => cubit.state.appearance,
    );
    final cubit = context.read<PreferencesCubit>();
    final platformDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final followsDevice = appearance.theme == ThemePreference.system;
    final isDark = switch (appearance.theme) {
      ThemePreference.system => platformDark,
      ThemePreference.light => false,
      ThemePreference.dark => true,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const SettingsSectionHeader('Theme'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _ThemeCard(
                    key: const ValueKey('theme-light'),
                    label: 'Light',
                    data: AppTheme.light(),
                    selected: !isDark,
                    onTap: () => cubit.setTheme(ThemePreference.light),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ThemeCard(
                    key: const ValueKey('theme-dark'),
                    label: 'Dark',
                    data: AppTheme.dark(),
                    selected: isDark,
                    onTap: () => cubit.setTheme(ThemePreference.dark),
                  ),
                ),
              ],
            ),
          ),
          SwitchListTile(
            key: const ValueKey('theme-system'),
            title: const Text('Match device theme'),
            subtitle: const Text('Switch with your phone’s Light/Dark setting'),
            value: followsDevice,
            onChanged: (on) => cubit.setTheme(
              on
                  ? ThemePreference.system
                  : (platformDark
                        ? ThemePreference.dark
                        : ThemePreference.light),
            ),
          ),
          SwitchListTile(
            key: const ValueKey('glass-effect'),
            title: const Text('Glass effect'),
            subtitle: const Text(
              'Frosted bars and cards over soft colour. Turn off for flat '
              'surfaces and less GPU work.',
            ),
            value: appearance.glass,
            onChanged: cubit.setGlass,
          ),
          const SettingsSectionHeader('Text'),
          const ListTile(
            title: Text('Font'),
            subtitle: Text('Plus Jakarta Sans'),
          ),
          const ListTile(
            title: Text('Tabular numbers'),
            subtitle: Text(
              'Digits keep a fixed width, so live prices do not jitter',
            ),
            trailing: Text(
              '1,234.50',
              style: TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    super.key,
    required this.label,
    required this.data,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final ThemeData data;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = data.colorScheme;
    final outer = Theme.of(context).colorScheme;
    Widget bar(double width, Color color) => Container(
      width: width,
      height: 8,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: '$label theme',
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 120,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? outer.primary : outer.outlineVariant,
                  width: selected ? 3 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(48, scheme.onSurface),
                  const SizedBox(height: 10),
                  Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      bar(28, scheme.primary),
                      const Spacer(),
                      bar(20, data.extension<MarketColors>()!.gain),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 18,
                  color: selected ? outer.primary : outer.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
