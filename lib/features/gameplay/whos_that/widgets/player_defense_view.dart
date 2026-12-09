import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/models/whos_that_models.dart';
import '../../shared/countdown_timer_card.dart';
import 'voting_reveal_view.dart';

/// Optional 15-second verbal defence stage for the player(s) picked by the room.
///
/// Purely a lightweight visual timer for an in-person conversation — never uses
/// the microphone, camera, or recording.
class PlayerDefenseView extends StatelessWidget {
  const PlayerDefenseView({
    super.key,
    required this.result,
    required this.onSelectReaction,
    this.durationSeconds = 15,
  });

  final WhosThatRoundResult result;
  final ValueChanged<WhosThatReaction> onSelectReaction;
  final int durationSeconds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final names = result.winners.map((p) => p.nickname).join(' & ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: AppColors.coral.withValues(alpha: 0.72),
              width: 1.6,
            ),
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                alignment: WrapAlignment.center,
                children: [
                  for (final winner in result.winners)
                    PlayerAvatar(
                      nickname: winner.nickname,
                      avatarIndex: winner.avatarIndex,
                      size: 56,
                      highlighted: true,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'DEFEND YOURSELF',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.coral,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '$names, care to explain yourself? 😂',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                result.prompt.text,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        CountdownTimerCard(
          key: const Key('defense-timer-card'),
          durationSeconds: durationSeconds,
          valueKey: const Key('defense-timer-value'),
          toggleKey: const Key('defense-timer-toggle'),
          resetKey: const Key('defense-timer-reset'),
        ),
        const SizedBox(height: AppSpacing.md),
        WhosThatReactionStrip(
          selectedReaction: result.reaction,
          onSelectReaction: onSelectReaction,
        ),
      ],
    );
  }
}
