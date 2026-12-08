import 'package:material_ui/material_ui.dart';

import '../../domain/watchlist_rules.dart';

/// Asks for a watchlist name, validating inline as the user types.
///
/// Returns the entered name, or `null` if cancelled.
Future<String?> showWatchlistNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required String? Function(String name) validate,
  String initialName = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _WatchlistNameDialog(
      title: title,
      confirmLabel: confirmLabel,
      validate: validate,
      initialName: initialName,
    ),
  );
}

class _WatchlistNameDialog extends StatefulWidget {
  const _WatchlistNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.validate,
    required this.initialName,
  });

  final String title;
  final String confirmLabel;
  final String? Function(String name) validate;
  final String initialName;

  @override
  State<_WatchlistNameDialog> createState() => _WatchlistNameDialogState();
}

class _WatchlistNameDialogState extends State<_WatchlistNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  late String? _error = widget.validate(widget.initialName);
  bool _edited = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) => setState(() {
    _edited = true;
    _error = widget.validate(value);
  });

  void _submit() {
    if (_error != null) {
      setState(() => _edited = true);
      return;
    }
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: WatchlistRules.maxNameLength,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          hintText: 'e.g. Banks',
          errorText: _edited ? _error : null,
        ),
        onChanged: _onChanged,
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _error == null ? _submit : null,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Confirms deleting a watchlist. Returns `true` if confirmed.
Future<bool> confirmDeleteWatchlist(
  BuildContext context, {
  required String name,
  required int stockCount,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Delete "$name"?'),
      content: Text(
        stockCount == 0
            ? 'This watchlist is empty.'
            : 'Its $stockCount ${stockCount == 1 ? 'stock' : 'stocks'} '
                  'will be removed from this list. Your holdings are not '
                  'affected.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
