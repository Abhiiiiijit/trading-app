import 'package:equatable/equatable.dart';

/// Which theme the app uses.
enum ThemePreference { system, light, dark }

/// How the app looks: theme and the frosted-glass effect.
final class Appearance extends Equatable {
  const Appearance({this.theme = ThemePreference.system, this.glass = true});

  static const initial = Appearance();

  final ThemePreference theme;

  /// Frosted bars and sheets over soft colour glows. Off = flat surfaces.
  final bool glass;

  Appearance copyWith({ThemePreference? theme, bool? glass}) =>
      Appearance(theme: theme ?? this.theme, glass: glass ?? this.glass);

  @override
  List<Object?> get props => [theme, glass];
}
