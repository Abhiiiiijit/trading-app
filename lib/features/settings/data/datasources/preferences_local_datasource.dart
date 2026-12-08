import 'dart:convert';

import '../../../../core/storage/key_value_store.dart';
import '../../domain/entities/appearance.dart';
import '../../domain/entities/user_profile.dart';

/// Stores appearance and profile as small JSON objects.
///
/// Unreadable values fall back to the defaults: a preference isn't worth an
/// error message.
final class PreferencesLocalDataSource {
  const PreferencesLocalDataSource(this._store);

  static const appearanceKey = 'appearance';
  static const profileKey = 'user_profile';

  final KeyValueStore _store;

  Appearance? readAppearance() {
    final json = _decode(appearanceKey);
    if (json case {'theme': final String theme, 'glass': final bool glass}) {
      for (final value in ThemePreference.values) {
        if (value.name == theme) return Appearance(theme: value, glass: glass);
      }
    }
    return null;
  }

  Future<void> writeAppearance(Appearance appearance) => _store.write(
    appearanceKey,
    jsonEncode({'theme': appearance.theme.name, 'glass': appearance.glass}),
  );

  UserProfile? readProfile() {
    final json = _decode(profileKey);
    if (json case {
      'name': final String name,
      'initials': final String initials,
      'color': final int color,
    }) {
      return UserProfile(
        displayName: name,
        initials: initials,
        avatarColor: color,
      );
    }
    return null;
  }

  Future<void> writeProfile(UserProfile profile) => _store.write(
    profileKey,
    jsonEncode({
      'name': profile.displayName,
      'initials': profile.initials,
      'color': profile.avatarColor,
    }),
  );

  Object? _decode(String key) {
    final raw = _store.read(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }
}
