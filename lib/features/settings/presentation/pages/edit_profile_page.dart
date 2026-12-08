import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/user_profile.dart';
import '../../domain/usecases/preferences_usecases.dart';
import '../cubit/preferences_cubit.dart';
import '../widgets/profile_avatar.dart';

/// Profile › Edit profile: display name, initials and avatar colour.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final UserProfile _initial = context
      .read<PreferencesCubit>()
      .state
      .profile;
  late final _name = TextEditingController(text: _initial.displayName);
  late final _initials = TextEditingController(text: _initial.initials);
  late int _color = _initial.avatarColor;

  /// Initials follow the name until the user types their own.
  late bool _initialsEdited =
      _initial.initials != UpdateUserProfile.initialsOf(_initial.displayName);
  String? _nameError;

  @override
  void dispose() {
    _name.dispose();
    _initials.dispose();
    super.dispose();
  }

  void _onNameChanged(String name) {
    setState(() {
      _nameError = null;
      if (!_initialsEdited) _initials.text = UpdateUserProfile.initialsOf(name);
    });
  }

  void _save() {
    final failure = context.read<PreferencesCubit>().updateProfile(
      displayName: _name.text,
      initials: _initials.text,
      avatarColor: _color,
    );
    if (failure != null) {
      setState(() => _nameError = failure.message);
      return;
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Profile saved')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initials = _initials.text.trim().isEmpty
        ? UpdateUserProfile.initialsOf(_name.text)
        : _initials.text.trim().toUpperCase();
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Center(
            child: ProfileAvatar(
              initials: initials,
              colorIndex: _color,
              size: 88,
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            key: const ValueKey('profile-name'),
            controller: _name,
            onChanged: _onNameChanged,
            textCapitalization: TextCapitalization.words,
            inputFormatters: [
              LengthLimitingTextInputFormatter(UserProfile.maxNameLength),
            ],
            decoration: InputDecoration(
              labelText: 'Display name',
              errorText: _nameError,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('profile-initials'),
            controller: _initials,
            onChanged: (_) => setState(() => _initialsEdited = true),
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              LengthLimitingTextInputFormatter(UserProfile.maxInitialsLength),
            ],
            decoration: const InputDecoration(
              labelText: 'Initials',
              helperText: 'Shown on your avatar',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            enabled: false,
            initialValue: 'Paper trading',
            decoration: const InputDecoration(
              labelText: 'Account type',
              suffixIcon: Icon(Icons.lock_outline),
            ),
          ),
          const SizedBox(height: 24),
          Text('Avatar colour', style: theme.textTheme.titleSmall),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < ProfileAvatar.palette.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Semantics(
                    label: 'Colour ${i + 1}',
                    selected: i == _color,
                    button: true,
                    child: GestureDetector(
                      onTap: () => setState(() => _color = i),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: ProfileAvatar.palette[i],
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: i == _color
                                ? theme.colorScheme.onSurface
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: i == _color
                            ? const Icon(Icons.check, color: Colors.white)
                            : null,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const ValueKey('save-profile'),
                  onPressed: _save,
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
