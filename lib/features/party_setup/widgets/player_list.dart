import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../domain/models/player.dart';

/// The active player roster, showing avatar, host badge, edit, and remove.
class PlayerList extends StatelessWidget {
  const PlayerList({
    super.key,
    required this.players,
    required this.hostPlayerId,
    required this.onEdit,
    required this.onRemove,
  });

  final List<Player> players;
  final String? hostPlayerId;
  final ValueChanged<Player> onEdit;
  final ValueChanged<Player> onRemove;

  @override
  Widget build(BuildContext context) {
    if (players.isEmpty) return const _EmptyPlayers();
    return Column(
      children: [
        for (final player in players)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _PlayerTile(
              key: Key('player-tile-${player.id}'),
              player: player,
              isHost: player.id == hostPlayerId,
              onEdit: () => onEdit(player),
              onRemove: () => onRemove(player),
            ),
          ),
      ],
    );
  }
}

class _PlayerTile extends StatelessWidget {
  const _PlayerTile({
    super.key,
    required this.player,
    required this.isHost,
    required this.onEdit,
    required this.onRemove,
  });

  final Player player;
  final bool isHost;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: InkWell(
        onTap: () {
          AppFeedbackScope.maybeRead(context)?.playSelect();
          onEdit();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs + 2,
            AppSpacing.xs,
            AppSpacing.xs + 2,
          ),
          child: Row(
            children: [
              PlayerAvatar(
                nickname: player.nickname,
                avatarIndex: player.avatarIndex,
                size: 40,
                isHost: isHost,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            player.nickname,
                            style: theme.textTheme.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isHost) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lime.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Text(
                              'HOST',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.lime,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      'Tap to edit name or avatar',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  AppFeedbackScope.maybeRead(context)?.playSelect();
                  onEdit();
                },
                tooltip: 'Edit ${player.nickname}',
                icon: Icon(
                  Icons.edit_outlined,
                  size: 19,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              IconButton(
                onPressed: () {
                  AppFeedbackScope.maybeRead(context)?.playButtonTap();
                  onRemove();
                },
                tooltip: 'Remove ${player.nickname}',
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyPlayers extends StatelessWidget {
  const _EmptyPlayers();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg + 4,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: scheme.outline.withValues(alpha: 0.8),
          width: 1.25,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.group_add_rounded,
            size: 32,
            color: AppColors.electricPurple.withValues(alpha: 0.9),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Your crew starts here',
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Add the first nickname above — they start as the Host.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
