import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/entities/holdings_sort.dart';

/// Lets the user pick a sort field; picking the current field flips the
/// direction. Resolves to the new sort, or `null` if dismissed.
Future<HoldingsSort?> showHoldingsSortSheet(
  BuildContext context,
  HoldingsSort current,
) {
  return showModalBottomSheet<HoldingsSort>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              'Sort holdings',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final field in HoldingsSortField.values)
            _SortOption(field: field, current: current),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

class _SortOption extends StatelessWidget {
  const _SortOption({required this.field, required this.current});

  final HoldingsSortField field;
  final HoldingsSort current;

  @override
  Widget build(BuildContext context) {
    final selected = current.field == field;
    final accent = Theme.of(context).colorScheme.primary;
    return ListTile(
      key: ValueKey('sort-${field.name}'),
      title: Text(field.label),
      subtitle: selected
          ? Text(
              sortDirectionLabel(current),
              style: TextStyle(color: context.marketColors.textSecondary),
            )
          : null,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: selected ? accent : null,
      ),
      trailing: selected
          ? Icon(
              current.descending ? Icons.arrow_downward : Icons.arrow_upward,
              color: accent,
            )
          : null,
      onTap: () =>
          Navigator.of(context)
              .pop(selected ? current.reversed() : HoldingsSort.by(field)),
    );
  }
}

/// "A → Z", "Highest first", … for the current direction.
String sortDirectionLabel(HoldingsSort sort) =>
    switch ((sort.field, sort.descending)) {
      (HoldingsSortField.symbol, false) => 'A → Z',
      (HoldingsSortField.symbol, true) => 'Z → A',
      (_, true) => 'Highest first',
      (_, false) => 'Lowest first',
    };
