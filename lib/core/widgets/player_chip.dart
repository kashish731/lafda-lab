import 'package:material_ui/material_ui.dart';

import '../../domain/models/player.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'player_avatar.dart';

export 'player_avatar.dart' show playerAvatarColor;

/// Compact pill showing a player's avatar, nickname, and optional host badge.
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
    final scheme = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: isHost
              ? AppColors.lime.withValues(alpha: 0.45)
              : scheme.outline.withValues(alpha: 0.7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xs + 2,
          AppSpacing.xs + 1,
          AppSpacing.sm + 4,
          AppSpacing.xs + 1,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PlayerAvatar(
              nickname: player.nickname,
              avatarIndex: player.avatarIndex,
              size: 26,
              isHost: isHost,
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                player.nickname,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isHost) ...[
              const SizedBox(width: AppSpacing.xs + 2),
              Text(
                'HOST',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.lime,
                  fontSize: 10,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
