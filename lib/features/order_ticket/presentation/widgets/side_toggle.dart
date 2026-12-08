import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../portfolio/domain/entities/order_side.dart';

/// BUY | SELL segmented control, green and red when selected.
class SideToggle extends StatelessWidget {
  const SideToggle({
    super.key,
    required this.side,
    required this.onChanged,
    this.enabled = true,
  });

  final OrderSide side;
  final ValueChanged<OrderSide> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.marketColors;
    return Container(
      height: 44,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          for (final option in OrderSide.values)
            Expanded(
              child: _Segment(
                label: option.label,
                selected: option == side,
                color: option == OrderSide.buy ? colors.buy : colors.sell,
                onTap: enabled ? () => onChanged(option) : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? color : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: selected
                    ? Colors.white
                    : context.marketColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
