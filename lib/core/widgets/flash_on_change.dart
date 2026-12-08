import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

/// Direction of the most recent change, used to pick the flash colour.
enum FlashDirection { up, down, none }

/// Briefly tints its background green (up) or red (down) whenever
/// [changeToken] changes.
///
/// Only the tint animates: [child] is passed through untouched, so the
/// animation repaints a single box and never rebuilds the text inside it.
class FlashOnChange extends StatefulWidget {
  const FlashOnChange({
    super.key,
    required this.changeToken,
    required this.direction,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(4)),
    this.duration = const Duration(milliseconds: 350),
  });

  /// Any value that differs whenever a new update arrives (e.g. a sequence).
  final Object changeToken;
  final FlashDirection direction;
  final Widget child;
  final BorderRadius borderRadius;
  final Duration duration;

  @override
  State<FlashOnChange> createState() => _FlashOnChangeState();
}

class _FlashOnChangeState extends State<FlashOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1, // start "faded out": no flash for the initial value
  );
  FlashDirection _flashing = FlashDirection.none;

  @override
  void didUpdateWidget(FlashOnChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.changeToken != widget.changeToken &&
        widget.direction != FlashDirection.none) {
      _flashing = widget.direction;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.marketColors;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final base = switch (_flashing) {
          FlashDirection.up => colors.gainFlash,
          FlashDirection.down => colors.lossFlash,
          FlashDirection.none => Colors.transparent,
        };
        final color = _controller.isCompleted
            ? Colors.transparent
            : Color.lerp(base, base.withValues(alpha: 0), _controller.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: widget.borderRadius,
          ),
          child: child,
        );
      },
    );
  }
}
