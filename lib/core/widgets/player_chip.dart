import 'package:material_ui/material_ui.dart';

import '../../domain/models/player.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'player_avatar.dart';

export 'player_avatar.dart' show playerAvatarColor;

/// Expressive neon-rimmed pill showing a player's glossy sticker avatar,
/// nickname, and optional host badge.
class PlayerChip extends StatelessWidget {
  const PlayerChip({
    super.key,
    required this.player,
    this.index = 0,
    this.isHost = false,
  });

  final Player player;
  final int index;
  final bool isHost;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = playerAvatarColor(player.avatarIndex);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: isHost
              ? AppColors.lime.withValues(alpha: 0.75)
              : accent.withValues(alpha: 0.48),
          width: isHost ? 1.5 : 1.1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(5, 4, AppSpacing.sm + 4, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PlayerAvatar(
              nickname: player.nickname,
              avatarIndex: player.avatarIndex,
              size: 28,
              isHost: isHost,
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                player.nickname,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.warmCream,
                  fontWeight: FontWeight.w800,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isHost) ...[
              const SizedBox(width: AppSpacing.xs + 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.lime,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  'HOST',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.obsidian,
                    fontSize: 9,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
