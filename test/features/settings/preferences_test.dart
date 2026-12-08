import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/error/failures.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/settings/data/datasources/preferences_local_datasource.dart';
import 'package:trading_app/features/settings/data/repositories/preferences_repository_impl.dart';
import 'package:trading_app/features/settings/domain/entities/appearance.dart';
import 'package:trading_app/features/settings/domain/entities/user_profile.dart';
import 'package:trading_app/features/settings/domain/usecases/preferences_usecases.dart';
import 'package:trading_app/features/settings/presentation/cubit/preferences_cubit.dart';

void main() {
  late InMemoryKeyValueStore store;
  late PreferencesRepositoryImpl repository;

  PreferencesCubit cubit() => PreferencesCubit(
    getAppearance: GetAppearance(repository),
    getProfile: GetUserProfile(repository),
    saveAppearance: SaveAppearance(repository),
    updateProfile: UpdateUserProfile(repository),
  );

  setUp(() {
    store = InMemoryKeyValueStore();
    repository = PreferencesRepositoryImpl(
      local: PreferencesLocalDataSource(store),
    );
  });

  test('defaults: system theme, glass on, demo profile', () {
    final state = cubit().state;
    expect(state.appearance, Appearance.initial);
    expect(state.appearance.theme, ThemePreference.system);
    expect(state.appearance.glass, isTrue);
    expect(state.profile, UserProfile.initial);
  });

  test('appearance changes are saved and read back on restart', () async {
    cubit()
      ..setTheme(ThemePreference.dark)
      ..setGlass(false);
    await pumpEventQueue();

    final restarted = PreferencesRepositoryImpl(
      local: PreferencesLocalDataSource(store),
    );
    expect(
      restarted.appearance,
      const Appearance(theme: ThemePreference.dark, glass: false),
    );
  });

  test('corrupt stored values fall back to the defaults', () {
    final local = PreferencesLocalDataSource(
      InMemoryKeyValueStore({
        PreferencesLocalDataSource.appearanceKey: '{not json',
        PreferencesLocalDataSource.profileKey: '{"name": 3}',
      }),
    );
    expect(local.readAppearance(), isNull);
    expect(local.readProfile(), isNull);
  });

  group('updateProfile', () {
    test('trims the name, upper-cases and caps the initials', () async {
      final c = cubit();
      final failure = c.updateProfile(
        displayName: '  Asha Rao  ',
        initials: 'arx',
        avatarColor: 2,
      );
      expect(failure, isNull);
      expect(
        c.state.profile,
        const UserProfile(
          displayName: 'Asha Rao',
          initials: 'AR',
          avatarColor: 2,
        ),
      );
      await pumpEventQueue();
      expect(PreferencesLocalDataSource(store).readProfile(), c.state.profile);
    });

    test('derives initials from the name when left empty', () {
      final c = cubit()
        ..updateProfile(
          displayName: 'Ravi Kumar Shah',
          initials: ' ',
          avatarColor: 0,
        );
      expect(c.state.profile.initials, 'RS');
    });

    test('rejects an empty name and keeps the old profile', () {
      final c = cubit();
      final failure = c.updateProfile(
        displayName: '   ',
        initials: 'X',
        avatarColor: 1,
      );
      expect(failure, isA<ValidationFailure>());
      expect(c.state.profile, UserProfile.initial);
    });

    test('rejects a name over the length limit', () {
      expect(
        UpdateUserProfile.validateName('x' * (UserProfile.maxNameLength + 1)),
        isNotNull,
      );
    });
  });
}
