import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/group_reaction.dart';
import '../../../../domain/models/player.dart';

/// Lightweight post-dare group reaction prompt in Pass the Phone mode.
class GroupReactionView extends StatelessWidget {
  const GroupReactionView({
    super.key,
    required this.player,
    required this.onSelectReaction,
    required this.onSkipReaction,
  });

  final Player player;
  final ValueChanged<GroupReaction> onSelectReaction;
  final VoidCallback onSkipReaction;

  Color _accentFor(GroupReaction reaction) => switch (reaction) {
    GroupReaction.legendary => AppColors.lime,
    GroupReaction.iconic => AppColors.coral,
    GroupReaction.chaotic => AppColors.electricPurple,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                PlayerAvatar(
                  nickname: player.nickname,
                  avatarIndex: player.avatarIndex,
                  size: 58,
                  highlighted: true,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'CROWD VERDICT',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.lime,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'How did ${player.nickname} do?',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Tap the group vibe to seal the moment.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final reaction in GroupReaction.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
            child: _ReactionButton(
              key: Key('reaction-${reaction.name}'),
              reaction: reaction,
              accent: _accentFor(reaction),
              onTap: () {
                AppFeedbackScope.maybeRead(context)?.playReveal();
                onSelectReaction(reaction);
              },
            ),
          ),
        Align(
          alignment: Alignment.center,
          child: TextButton(
            key: const Key('skip-reaction-button'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playButtonTap();
              onSkipReaction();
            },
            child: const Text('Skip reaction'),
          ),
        ),
      ],
    );
  }
}

class _ReactionButton extends StatelessWidget {
  const _ReactionButton({
    super.key,
    required this.reaction,
    required this.accent,
    required this.onTap,
  });

  final GroupReaction reaction;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TactilePress(
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: accent.withValues(alpha: 0.6), width: 1.4),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.card),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Text(reaction.emoji, style: const TextStyle(fontSize: 26)),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      reaction.label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: accent,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_forward_rounded, size: 18, color: accent),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
