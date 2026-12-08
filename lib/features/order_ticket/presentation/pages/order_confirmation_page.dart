import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/navigation/home_tab_cubit.dart';
import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../portfolio/domain/entities/order.dart';
import '../widgets/summary_row.dart';

/// Shown after an order executes. Displays the *executed* price.
class OrderConfirmationPage extends StatelessWidget {
  const OrderConfirmationPage({super.key, required this.order});

  static final _time = DateFormat('dd MMM yyyy, HH:mm:ss');

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.marketColors;
    final pnl = order.realizedPnl;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                builder: (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Icon(Icons.check_circle, size: 72, color: colors.gain),
              ),
              const SizedBox(height: 12),
              Text(
                'Order executed',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${order.side.label} · ${MoneyFormatter.quantity(order.quantity)} '
                '${order.symbol} @ ${MoneyFormatter.format(order.price)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Column(
                    children: [
                      SummaryRow(
                        label: 'Order value',
                        value: MoneyFormatter.format(order.value),
                        emphasize: true,
                      ),
                      if (pnl != null)
                        SummaryRow(
                          label: 'Realised P&L',
                          value: MoneyFormatter.format(pnl, signed: true),
                          valueColor: colors.forSign(pnl.sign),
                        ),
                      SummaryRow(
                        label: 'Balance after',
                        value: MoneyFormatter.format(order.balanceAfter),
                      ),
                      SummaryRow(label: 'Order ID', value: order.id),
                      SummaryRow(
                        label: 'Time',
                        value: _time.format(order.placedAt),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => AppRouter.goToSection(
                        context,
                        StocksSection.holdings,
                      ),
                      child: const Text('View holdings'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
