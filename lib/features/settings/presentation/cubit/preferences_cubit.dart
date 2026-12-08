import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/appearance.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/usecases/preferences_usecases.dart';

final class PreferencesState extends Equatable {
  const PreferencesState({required this.appearance, required this.profile});

  final Appearance appearance;
  final UserProfile profile;

  PreferencesState copyWith({Appearance? appearance, UserProfile? profile}) =>
      PreferencesState(
        appearance: appearance ?? this.appearance,
        profile: profile ?? this.profile,
      );

  @override
  List<Object?> get props => [appearance, profile];
}

/// App-wide appearance (theme, glass) and the user's profile.
class PreferencesCubit extends Cubit<PreferencesState> {
  PreferencesCubit({
    required GetAppearance getAppearance,
    required GetUserProfile getProfile,
    required this._saveAppearance,
    required this._updateProfile,
  }) : super(
         PreferencesState(
           appearance: getAppearance(noParams).valueOrNull!,
           profile: getProfile(noParams).valueOrNull!,
         ),
       );

  final SaveAppearance _saveAppearance;
  final UpdateUserProfile _updateProfile;

  void setTheme(ThemePreference theme) =>
      _appearance(state.appearance.copyWith(theme: theme));

  void setGlass(bool glass) =>
      _appearance(state.appearance.copyWith(glass: glass));

  /// Saves the profile, or returns the validation failure to show.
  Failure? updateProfile({
    required String displayName,
    required String initials,
    required int avatarColor,
  }) {
    switch (_updateProfile(
      UpdateUserProfileParams(
        displayName: displayName,
        initials: initials,
        avatarColor: avatarColor,
      ),
    )) {
      case Success(:final value):
        emit(state.copyWith(profile: value));
        return null;
      case Err(:final failure):
        return failure;
    }
  }

  void _appearance(Appearance appearance) {
    if (_saveAppearance(appearance) case Success(:final value)) {
      emit(state.copyWith(appearance: value));
    }
  }
}
