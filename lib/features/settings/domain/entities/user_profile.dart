import 'package:equatable/equatable.dart';

/// The paper-trading user's display details.
final class UserProfile extends Equatable {
  const UserProfile({
    this.displayName = defaultName,
    this.initials = defaultInitials,
    this.avatarColor = 0,
  });

  static const initial = UserProfile();
  static const defaultName = 'Demo Trader';
  static const defaultInitials = 'DT';
  static const maxNameLength = 30;
  static const maxInitialsLength = 2;

  /// Number of avatar colours offered (index into the app's palette).
  static const avatarColorCount = 5;

  final String displayName;
  final String initials;
  final int avatarColor;

  @override
  List<Object?> get props => [displayName, initials, avatarColor];
}
