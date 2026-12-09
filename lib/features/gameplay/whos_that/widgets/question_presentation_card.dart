import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/models/prompts.dart';
import '../../../lobby/widgets/mood_option_card.dart';

/// Dedicated editorial presentation card for a *Who's That?* question.
class QuestionPresentationCard extends StatelessWidget {
  const QuestionPresentationCard({
    super.key,
    required this.prompt,
    required this.roundNumber,
    required this.onSkip,
  });

  final WhosThatPrompt prompt;
  final int roundNumber;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = prompt.mood.accent;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      key: ValueKey('question-anim-${prompt.id}'),
      tween: Tween(begin: reducedMotion ? 1.0 : 0.95, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Read this out loud — everyone pick someone in your head.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: accent.withValues(alpha: 0.72),
                width: 1.6,
              ),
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
                    Container(
                      key: Key('question-category-${prompt.mood.name}'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm + 2,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(prompt.mood.icon, size: 15, color: accent),
                          const SizedBox(width: 6),
                          Text(
                            prompt.mood.label.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Q$roundNumber',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  "WHO'S MOST LIKELY TO...",
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.lime,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  prompt.text,
                  key: const Key('whos-that-question-text'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 23,
                    height: 1.32,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const Key('skip-prompt-button'),
                    onPressed: onSkip,
                    icon: const Icon(Icons.skip_next_rounded),
                    label: const Text('Skip prompt'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
