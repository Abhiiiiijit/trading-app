import '../../../../core/result/result.dart';
import '../entities/appearance.dart';
import '../entities/user_profile.dart';

/// Local user preferences: appearance and profile.
abstract interface class PreferencesRepository {
  Appearance get appearance;
  UserProfile get profile;

  /// Updates the in-memory value at once and saves it in the background.
  Result<Appearance> saveAppearance(Appearance appearance);

  /// Updates the in-memory value at once and saves it in the background.
  Result<UserProfile> saveProfile(UserProfile profile);
}
