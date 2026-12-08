import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/entities/order_side.dart';

/// Small BUY (green) / SELL (red) label.
class OrderSideChip extends StatelessWidget {
  const OrderSideChip(this.side, {super.key});

  final OrderSide side;

  @override
  Widget build(BuildContext context) {
    final colors = context.marketColors;
    final color = side == OrderSide.buy ? colors.buy : colors.sell;
    return Container(
      width: 44,
      padding: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        side.label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
