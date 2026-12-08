import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/widgets/change_text.dart';
import '../../../../core/widgets/flash_on_change.dart';
import '../../../../core/widgets/stock_logo.dart';
import '../../../market/domain/entities/quote.dart';
import '../../../portfolio/domain/entities/order_side.dart';
import '../cubit/order_ticket_cubit.dart';
import '../widgets/side_toggle.dart';
import '../widgets/summary_row.dart';

/// Feature 3: Buy/Sell ticket for a single stock (market order).
class OrderTicketPage extends StatefulWidget {
  const OrderTicketPage({super.key});

  @override
  State<OrderTicketPage> createState() => _OrderTicketPageState();
}

class _OrderTicketPageState extends State<OrderTicketPage> {
  final _quantity = TextEditingController();

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  /// Keeps the text field in step when the cubit changes the quantity
  /// (−/+/MAX) without fighting the user's cursor while typing.
  void _syncField(String input) {
    if (_quantity.text == input) return;
    _quantity.value = TextEditingValue(
      text: input,
      selection: TextSelection.collapsed(offset: input.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OrderTicketCubit, OrderTicketState>(
      listenWhen: (previous, current) =>
          previous.quantityInput != current.quantityInput ||
          previous.status != current.status,
      listener: (context, state) {
        _syncField(state.quantityInput);
        if (state.status == OrderTicketStatus.success) {
          AppRouter.showOrderConfirmation(context, state.executedOrder!);
        }
      },
      builder: (context, state) {
        final cubit = context.read<OrderTicketCubit>();
        final colors = context.marketColors;
        final editing = state.status == OrderTicketStatus.editing;
        final sideColor = state.side == OrderSide.buy
            ? colors.buy
            : colors.sell;
        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(
              children: [
                StockLogo(state.stock.symbol, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.stock.symbol,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        state.stock.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: colors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _LivePrice(quote: state.quote),
                    const SizedBox(height: 20),
                    SideToggle(
                      side: state.side,
                      enabled: editing,
                      onChanged: cubit.sideChanged,
                    ),
                    const SizedBox(height: 20),
                    _QuantityField(
                      controller: _quantity,
                      errorText: state.errorText,
                      enabled: editing,
                      onChanged: cubit.quantityChanged,
                      onSubmitted: cubit.submit,
                      onDecrement: cubit.decrement,
                      onIncrement: cubit.increment,
                      onMax: cubit.fillMax,
                    ),
                    const SizedBox(height: 16),
                    _Summary(state: state),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        key: const ValueKey('submit-order'),
                        style: FilledButton.styleFrom(
                          backgroundColor: sideColor,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: sideColor.withValues(
                            alpha: 0.35,
                          ),
                          disabledForegroundColor: Colors.white.withValues(
                            alpha: 0.7,
                          ),
                        ),
                        onPressed: state.canSubmit ? cubit.submit : null,
                        child: state.status == OrderTicketStatus.editing
                            ? Text(
                                _submitLabel(state),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                ),
                              )
                            : const SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Market order · executes at the live price when you tap',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: colors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _submitLabel(OrderTicketState state) {
    final quantity = state.check.quantity;
    final what = quantity == null
        ? state.stock.symbol
        : '${MoneyFormatter.quantity(quantity)} ${state.stock.symbol}';
    return '${state.side.label} $what @ MARKET';
  }
}

class _LivePrice extends StatelessWidget {
  const _LivePrice({required this.quote});

  final Quote quote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          'LTP',
          style: theme.textTheme.labelSmall?.copyWith(
            color: context.marketColors.textSecondary,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        FlashOnChange(
          changeToken: quote.sequence,
          direction: switch (quote.direction) {
            TickDirection.up => FlashDirection.up,
            TickDirection.down => FlashDirection.down,
            TickDirection.unchanged => FlashDirection.none,
          },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: Text(
              MoneyFormatter.format(quote.lastPrice),
              key: const ValueKey('ticket-ltp'),
              style: AppTextStyles.numeric(theme.textTheme.headlineMedium!)
                  .copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ChangeAmountText(quote.change, textAlign: TextAlign.center),
            const SizedBox(width: 8),
            ChangePercentText(
              quote.changePercent,
              directionSign: quote.change.sign,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ],
    );
  }
}

class _QuantityField extends StatelessWidget {
  const _QuantityField({
    required this.controller,
    required this.errorText,
    required this.enabled,
    required this.onChanged,
    required this.onSubmitted,
    required this.onDecrement,
    required this.onIncrement,
    required this.onMax,
  });

  final TextEditingController controller;
  final String? errorText;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onMax;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            key: const ValueKey('quantity-field'),
            controller: controller,
            enabled: enabled,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            style: AppTextStyles.numeric(
              Theme.of(context).textTheme.titleMedium!,
            ),
            decoration: InputDecoration(
              labelText: 'Quantity',
              hintText: '0',
              errorText: errorText,
              errorMaxLines: 2,
            ),
            onChanged: onChanged,
            onSubmitted: (_) => onSubmitted(),
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              IconButton.outlined(
                tooltip: 'Decrease quantity',
                onPressed: enabled ? onDecrement : null,
                icon: const Icon(Icons.remove),
              ),
              IconButton.outlined(
                tooltip: 'Increase quantity',
                onPressed: enabled ? onIncrement : null,
                icon: const Icon(Icons.add),
              ),
              const SizedBox(width: 4),
              OutlinedButton(
                onPressed: enabled ? onMax : null,
                child: const Text('MAX'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state});

  final OrderTicketState state;

  @override
  Widget build(BuildContext context) {
    final value = state.estimatedValue;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          children: [
            SummaryRow(
              key: const ValueKey('estimated-value'),
              label: 'Est. order value',
              value: value == null ? '—' : MoneyFormatter.format(value),
              emphasize: true,
            ),
            SummaryRow(
              label: 'Available balance',
              value: MoneyFormatter.format(state.availableBalance),
            ),
            SummaryRow(
              label: 'Held',
              value:
                  '${MoneyFormatter.quantity(state.heldQuantity)} '
                  '${state.heldQuantity == 1 ? 'share' : 'shares'}',
            ),
          ],
        ),
      ),
    );
  }
}
