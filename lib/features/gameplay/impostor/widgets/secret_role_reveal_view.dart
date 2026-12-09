import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/models/player.dart';

/// Secret-file style private role card shown to one player at a time.
///
/// Regular players see the secret word and category. The impostor sees ONLY the
/// category and contextual hint — never the secret word.
class SecretRoleRevealView extends StatelessWidget {
  const SecretRoleRevealView({
    super.key,
    required this.player,
    required this.isImpostor,
    required this.category,
    required this.secretOrHint,
    required this.onSkipWord,
  });

  final Player player;
  final bool isImpostor;
  final String category;
  final String secretOrHint;
  final VoidCallback onSkipWord;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = isImpostor ? AppColors.coral : AppColors.lime;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      key: ValueKey('role-reveal-anim-${player.id}'),
      tween: Tween(begin: reducedMotion ? 1.0 : 0.94, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        key: const Key('secret-role-card'),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: accent.withValues(alpha: 0.78), width: 1.8),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.14),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PlayerAvatar(
                  nickname: player.nickname,
                  avatarIndex: player.avatarIndex,
                  size: 44,
                  highlighted: true,
                ),
                const SizedBox(width: AppSpacing.sm + 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOP SECRET · FOR ${player.nickname.toUpperCase()} ONLY',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isImpostor
                            ? "YOU'RE THE IMPOSTOR."
                            : "YOU'RE IN THE CLEAR.",
                        key: const Key('role-headline'),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 4,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: scheme.outline.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Text(
                    'CATEGORY · ${category.toUpperCase()}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md + 2),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppRadius.button),
                border: Border.all(color: accent.withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isImpostor
                        ? "You don't know the secret word. Blend in."
                        : 'Your secret word is...',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (isImpostor) ...[
                    Text(
                      'CONTEXTUAL HINT',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.coral,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      secretOrHint,
                      key: const Key('impostor-hint-text'),
                      style: theme.textTheme.bodyLarge,
                    ),
                  ] else
                    Text(
                      '⚡ $secretOrHint',
                      key: const Key('secret-word-text'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: AppColors.warmCream,
                        fontSize: 24,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              isImpostor
                  ? 'Listen carefully to everyone else and drop a short clue '
                        'that sounds like you belong.'
                  : 'Give a short clue that proves you know it — without '
                        'handing the exact word to The Impostor.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const Key('skip-word-redeal-button'),
                onPressed: onSkipWord,
                icon: const Icon(Icons.skip_next_rounded, size: 18),
                label: const Text('Skip word & redeal'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
