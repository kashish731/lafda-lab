import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/models/player.dart';

/// Privacy curtain shown between turns in Pass the Phone mode so secret votes
/// and impostor roles stay hidden while the phone changes hands.
class PassPhoneCurtain extends StatelessWidget {
  const PassPhoneCurtain({
    super.key,
    required this.nextPlayer,
    required this.onReady,
    this.subtitle = 'Keep the screen tilted away from everyone else.',
  });

  final Player nextPlayer;
  final VoidCallback onReady;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 4,
                vertical: AppSpacing.xs + 1,
              ),
              decoration: BoxDecoration(
                color: AppColors.electricPurple.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.visibility_off_rounded,
                    size: 15,
                    color: AppColors.lime,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'PRIVATE SCREEN',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.lime,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PlayerAvatar(
              nickname: nextPlayer.nickname,
              avatarIndex: nextPlayer.avatarIndex,
              size: 64,
              highlighted: true,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Pass the phone to ${nextPlayer.nickname}',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TactilePress(
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    AppFeedbackScope.maybeRead(context)?.playSelect();
                    onReady();
                  },
                  icon: const Icon(Icons.lock_open_rounded),
                  label: Text("I'm ${nextPlayer.nickname} — tap to reveal"),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
