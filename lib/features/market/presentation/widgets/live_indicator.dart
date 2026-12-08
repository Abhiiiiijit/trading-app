import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../bloc/market_bloc.dart';

/// "● LIVE · 21 t/s" — grey "PAUSED" when the feed is paused.
class LiveIndicator extends StatelessWidget {
  const LiveIndicator({super.key, required this.isPaused});

  final bool isPaused;

  @override
  Widget build(BuildContext context) {
    final colors = context.marketColors;
    final tps = context.select<MarketBloc, int>(
      (bloc) => bloc.state.measuredTicksPerSecond,
    );
    final color = isPaused ? colors.textDisabled : colors.live;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8, color: color),
        const SizedBox(width: 6),
        Text(
          isPaused ? 'PAUSED' : 'LIVE · $tps t/s',
          style: AppTextStyles.numeric(Theme.of(context).textTheme.labelMedium!)
              .copyWith(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
