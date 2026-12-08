import 'package:material_ui/material_ui.dart';

/// Scaffold for a Stocks section, drawn over the shell's background.
///
/// The shell's floating bar covers the bottom of the screen. This scaffold
/// reserves that height as an invisible bottom bar, so its FAB and
/// SnackBars sit above the floating bar, while [extendBody] still lets the
/// list scroll underneath it.
class SectionScaffold extends StatelessWidget {
  const SectionScaffold({
    super.key,
    required this.body,
    this.floatingActionButton,
  });

  final Widget body;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    final covered = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: SizedBox(height: covered),
    );
  }
}
