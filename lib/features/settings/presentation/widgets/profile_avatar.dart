import 'package:material_ui/material_ui.dart';

/// Initials on a coloured circle.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.initials,
    required this.colorIndex,
    this.size = 48,
  });

  /// Background colours offered in Edit profile.
  static const palette = [
    Color(0xFF6750A4),
    Color(0xFF0B6BCB),
    Color(0xFF00796B),
    Color(0xFFB3261E),
    Color(0xFF8C5000),
  ];

  final String initials;
  final int colorIndex;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette[colorIndex.clamp(0, palette.length - 1)],
        shape: BoxShape.circle,
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
