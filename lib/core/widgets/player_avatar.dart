import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Curated avatar icon badges for player personalisation.
const List<IconData> playerAvatarIcons = [
  Icons.bolt_rounded,
  Icons.local_fire_department_rounded,
  Icons.auto_awesome_rounded,
  Icons.nightlight_round,
  Icons.music_note_rounded,
  Icons.theater_comedy_rounded,
  Icons.casino_rounded,
  Icons.rocket_launch_rounded,
];

const List<String> playerAvatarNames = [
  'Spark',
  'Flame',
  'Star',
  'Night Owl',
  'DJ',
  'Wildcard',
  'Lucky',
  'Chaos',
];

/// Returns the deterministic colour for [avatarIndex].
Color playerAvatarColor(int avatarIndex) {
  final safeIndex = avatarIndex.abs() % AppColors.avatarPalette.length;
  return AppColors.avatarPalette[safeIndex];
}

/// Returns the icon for [avatarIndex].
IconData playerAvatarIcon(int avatarIndex) {
  final safeIndex = avatarIndex.abs() % playerAvatarIcons.length;
  return playerAvatarIcons[safeIndex];
}

/// Expressive circular avatar showing a player's chosen colour + badge icon,
/// with optional host crown indicator or active spotlight glow.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.nickname,
    required this.avatarIndex,
    this.size = 40,
    this.isHost = false,
    this.highlighted = false,
    this.showIcon = true,
  });

  final String nickname;
  final int avatarIndex;
  final double size;
  final bool isHost;
  final bool highlighted;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final bg = playerAvatarColor(avatarIndex);
    final fg = bg.computeLuminance() > 0.34
        ? AppColors.midnight
        : AppColors.white;
    final initial = nickname.isEmpty
        ? '?'
        : String.fromCharCode(nickname.runes.first).toUpperCase();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bg,
            border: Border.all(
              color: highlighted
                  ? AppColors.lime
                  : AppColors.midnight.withValues(alpha: 0.4),
              width: highlighted ? 3 : 1.5,
            ),
            boxShadow: highlighted
                ? [
                    BoxShadow(
                      color: AppColors.lime.withValues(alpha: 0.45),
                      blurRadius: 14,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: showIcon
              ? Icon(playerAvatarIcon(avatarIndex), color: fg, size: size * 0.5)
              : Text(
                  initial,
                  style: TextStyle(
                    color: fg,
                    fontSize: size * 0.44,
                    fontWeight: FontWeight.w900,
                  ),
                ),
        ),
        if (isHost)
          Positioned(
            right: -2,
            top: -3,
            child: Container(
              width: size * 0.42,
              height: size * 0.42,
              decoration: BoxDecoration(
                color: AppColors.lime,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.midnight, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.star_rounded,
                color: AppColors.midnight,
                size: size * 0.27,
              ),
            ),
          ),
      ],
    );
  }
}
