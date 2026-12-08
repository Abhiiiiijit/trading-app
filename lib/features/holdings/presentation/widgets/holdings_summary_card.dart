import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/money/money.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/money/percent.dart';
import '../../../portfolio/presentation/bloc/portfolio_bloc.dart';
import '../../domain/entities/holdings_summary.dart';
import '../bloc/holdings_bloc.dart';

/// Live totals: current value, invested, total and day's P&L, and cash.
///
/// Rebuilds only when the totals change (at most once per frame).
class HoldingsSummaryCard extends StatelessWidget {
  const HoldingsSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.marketColors;
    return BlocSelector<HoldingsBloc, HoldingsState, HoldingsSummary>(
      selector: (state) => state.view.summary,
      builder: (context, summary) => Container(
        key: const ValueKey('holdings-summary'),
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Metric(
                    label: 'Current value',
                    value: MoneyFormatter.format(summary.currentValue),
                    valueKey: const ValueKey('summary-current'),
                    large: true,
                  ),
                ),
                Expanded(
                  child: _Metric(
                    label: 'Total P&L',
                    value: _signed(summary.pnl),
                    detail: summary.pnlPercent,
                    sign: summary.pnl.sign,
                    valueKey: const ValueKey('summary-pnl'),
                    large: true,
                    alignEnd: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Metric(
                    label: 'Invested',
                    value: MoneyFormatter.format(summary.invested),
                    valueKey: const ValueKey('summary-invested'),
                  ),
                ),
                Expanded(
                  child: _Metric(
                    label: "Day's P&L",
                    value: _signed(summary.dayPnl),
                    detail: summary.dayPnlPercent,
                    sign: summary.dayPnl.sign,
                    valueKey: const ValueKey('summary-day-pnl'),
                    alignEnd: true,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Text(
                  'Available cash',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.textSecondary),
                ),
                const Spacer(),
                BlocSelector<PortfolioBloc, PortfolioState, Money>(
                  selector: (state) => state.portfolio.balance,
                  builder: (context, balance) => Text(
                    MoneyFormatter.format(balance),
                    style: AppTextStyles.numeric(
                      Theme.of(context).textTheme.bodyMedium!,
                    ),
                  ),
                ),
              ],
            ),
            if (summary.unpricedCount > 0) ...[
              const SizedBox(height: 8),
              Text(
                '${summary.unpricedCount} holding(s) have no live price and '
                'are counted at cost.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.warning),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _signed(Money amount) =>
      MoneyFormatter.format(amount, signed: true, withSymbol: true);
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.valueKey,
    this.detail,
    this.sign,
    this.large = false,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Key valueKey;
  final Percent? detail;
  final int? sign;
  final bool large;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.marketColors;
    final color = sign == null ? null : colors.forSign(sign!);
    final base = large
        ? theme.textTheme.titleLarge!
        : theme.textTheme.titleSmall!;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            key: valueKey,
            maxLines: 1,
            style: AppTextStyles.numeric(base)
                .copyWith(fontWeight: FontWeight.w600, color: color),
          ),
        ),
        if (detail != null)
          Text(
            '${switch (sign) {
              final s? when s > 0 => '▲ ',
              final s? when s < 0 => '▼ ',
              _ => '',
            }}${MoneyFormatter.percent(detail!)}',
            style: AppTextStyles.numeric(theme.textTheme.bodySmall!)
                .copyWith(color: color),
          ),
      ],
    );
  }
}
