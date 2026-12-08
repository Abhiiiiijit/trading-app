import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/appearance.dart';
import '../entities/user_profile.dart';
import '../repositories/preferences_repository.dart';

final class GetAppearance implements SyncUseCase<Appearance, NoParams> {
  const GetAppearance(this._repository);

  final PreferencesRepository _repository;

  @override
  Result<Appearance> call(NoParams params) => Success(_repository.appearance);
}

final class SaveAppearance implements SyncUseCase<Appearance, Appearance> {
  const SaveAppearance(this._repository);

  final PreferencesRepository _repository;

  @override
  Result<Appearance> call(Appearance params) =>
      _repository.saveAppearance(params);
}

final class GetUserProfile implements SyncUseCase<UserProfile, NoParams> {
  const GetUserProfile(this._repository);

  final PreferencesRepository _repository;

  @override
  Result<UserProfile> call(NoParams params) => Success(_repository.profile);
}

final class UpdateUserProfileParams extends Equatable {
  const UpdateUserProfileParams({
    required this.displayName,
    required this.initials,
    required this.avatarColor,
  });

  final String displayName;
  final String initials;
  final int avatarColor;

  @override
  List<Object?> get props => [displayName, initials, avatarColor];
}

/// Validates and saves the profile. Names are trimmed; initials are
/// upper-cased; an empty initials field is derived from the name.
final class UpdateUserProfile
    implements SyncUseCase<UserProfile, UpdateUserProfileParams> {
  const UpdateUserProfile(this._repository);

  final PreferencesRepository _repository;

  /// `null` when [name] is acceptable, otherwise the problem to show.
  static String? validateName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Enter a name';
    if (trimmed.length > UserProfile.maxNameLength) {
      return 'Use at most ${UserProfile.maxNameLength} characters';
    }
    return null;
  }

  /// Up to two letters from the first and last words of [name].
  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (words.isEmpty) return UserProfile.defaultInitials;
    final first = words.first[0];
    final last = words.length > 1 ? words.last[0] : '';
    return (first + last).toUpperCase();
  }

  @override
  Result<UserProfile> call(UpdateUserProfileParams params) {
    final problem = validateName(params.displayName);
    if (problem != null) return Err(ValidationFailure(problem));
    final name = params.displayName.trim();
    var initials = params.initials.trim().toUpperCase();
    if (initials.isEmpty) initials = initialsOf(name);
    if (initials.length > UserProfile.maxInitialsLength) {
      initials = initials.substring(0, UserProfile.maxInitialsLength);
    }
    final color = params.avatarColor.clamp(0, UserProfile.avatarColorCount - 1);
    return _repository.saveProfile(
      UserProfile(displayName: name, initials: initials, avatarColor: color),
    );
  }
}
