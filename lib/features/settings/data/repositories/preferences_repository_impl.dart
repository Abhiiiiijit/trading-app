import '../../../../core/result/result.dart';
import '../../../../core/utils/serial_task_queue.dart';
import '../../domain/entities/appearance.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/preferences_repository.dart';
import '../datasources/preferences_local_datasource.dart';

final class PreferencesRepositoryImpl implements PreferencesRepository {
  PreferencesRepositoryImpl({required this._local})
    : _appearance = _local.readAppearance() ?? Appearance.initial,
      _profile = _local.readProfile() ?? UserProfile.initial;

  final PreferencesLocalDataSource _local;
  final _writes = SerialTaskQueue();
  Appearance _appearance;
  UserProfile _profile;

  @override
  Appearance get appearance => _appearance;

  @override
  UserProfile get profile => _profile;

  @override
  Result<Appearance> saveAppearance(Appearance appearance) {
    _appearance = appearance;
    // A lost preference is harmless: keep the in-memory value and move on.
    _writes.run(() => _local.writeAppearance(appearance)).ignore();
    return Success(appearance);
  }

  @override
  Result<UserProfile> saveProfile(UserProfile profile) {
    _profile = profile;
    _writes.run(() => _local.writeProfile(profile)).ignore();
    return Success(profile);
  }
}
