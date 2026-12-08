import 'package:equatable/equatable.dart';

/// A one-off message for the UI to show (e.g. in a SnackBar).
///
/// [id] makes two identical texts distinct so listeners fire for each.
final class UiMessage extends Equatable {
  const UiMessage(this.id, this.text);

  final int id;
  final String text;

  @override
  List<Object?> get props => [id, text];
}
