import 'dart:ui' show ImageFilter;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/settings/presentation/cubit/preferences_cubit.dart';

/// A frosted surface for bars, tabs and sheets.
///
/// With the Glass effect on (Profile › Appearance) the content behind is
/// blurred through a translucent tint with a thin edge highlight. With it off
/// the surface is a plain opaque container, which also skips the blur cost.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.elevated = false,
    this.border = true,
  });

  final Widget child;
  final BorderRadius borderRadius;

  /// Adds a soft shadow, for surfaces floating over content.
  final bool elevated;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final glass = context.select<PreferencesCubit, bool>(
      (cubit) => cubit.state.appearance.glass,
    );
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final shadow = elevated
        ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.4 : 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ]
        : null;
    if (!glass) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: borderRadius,
          border: border ? Border.all(color: scheme.outlineVariant) : null,
          boxShadow: shadow,
        ),
        child: ClipRRect(borderRadius: borderRadius, child: child),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: borderRadius, boxShadow: shadow),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.white.withValues(alpha: 0.55),
              borderRadius: borderRadius,
              border: border
                  ? Border.all(
                      color: Colors.white.withValues(alpha: dark ? 0.12 : 0.7),
                    )
                  : null,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Soft colour glows behind a screen, which the [Glass] surfaces frost.
///
/// Drawn only with the Glass effect on; otherwise just the plain surface.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final glass = context.select<PreferencesCubit, bool>(
      (cubit) => cubit.state.appearance.glass,
    );
    if (!glass) return child;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final glows = dark
        ? const [Color(0x664C8DFF), Color(0x558B5CF6), Color(0x4414B8A6)]
        : const [Color(0x55B69DF8), Color(0x44F9A8D4), Color(0x447DD3FC)];
    Widget glow(Alignment at, Color color, double size) => Align(
      alignment: at,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: Stack(
                children: [
                  glow(const Alignment(-1.3, -1.0), glows[0], 420),
                  glow(const Alignment(1.4, -0.2), glows[1], 380),
                  glow(const Alignment(-0.8, 1.1), glows[2], 400),
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
