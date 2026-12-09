import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/player.dart';

/// Last-chance 6-word multiple-choice guess shown when the room catches
/// The Impostor by strict vote plurality.
///
/// Preserves the exact 6-word mechanic (1 secret word + 5 decoys, 1 pick).
class FinalGuessView extends StatelessWidget {
  const FinalGuessView({
    super.key,
    required this.impostor,
    required this.category,
    required this.wordChoices,
    required this.onGuess,
    required this.onSkipGuess,
  });

  final Player impostor;
  final String category;
  final List<String> wordChoices;
  final ValueChanged<String> onGuess;
  final VoidCallback onSkipGuess;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.coral, width: 1.8),
            boxShadow: [
              BoxShadow(
                color: AppColors.coral.withValues(alpha: 0.16),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              PlayerAvatar(
                nickname: impostor.nickname,
                avatarIndex: impostor.avatarIndex,
                size: 54,
                highlighted: true,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CAUGHT IN 4K.',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.coral,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${impostor.nickname.toUpperCase()} WAS THE IMPOSTOR.',
                      key: const Key('impostor-caught-headline'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Last chance: pick the secret word in "$category" from '
                      'these ${wordChoices.length} options to steal the win.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'PICK THE SECRET WORD (1 SHOT)',
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final word in wordChoices)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: TactilePress(
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: Key('word-guess-$word'),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                  ),
                  onPressed: () => onGuess(word),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        size: 18,
                        color: AppColors.lime,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(word, style: theme.textTheme.titleMedium),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            key: const Key('skip-impostor-guess-button'),
            onPressed: onSkipGuess,
            child: const Text('Skip guess'),
          ),
        ),
      ],
    );
  }
}
