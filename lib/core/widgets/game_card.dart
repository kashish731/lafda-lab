import 'package:material_ui/material_ui.dart';

import '../../app/app_feedback_scope.dart';
import '../../domain/models/game_definition.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'game_emblem.dart';
import 'status_badge.dart';
import 'tactile_press.dart';

/// Presentation-only visuals and editorial metadata for each game.
extension GameVisuals on GameId {
  IconData get icon => switch (this) {
    GameId.whosThat => Icons.how_to_vote_rounded,
    GameId.dareRoulette => Icons.casino_rounded,
    GameId.impostor => Icons.theater_comedy_rounded,
  };

  Color get accent => switch (this) {
    GameId.whosThat => AppColors.electricPurple,
    GameId.dareRoulette => AppColors.coral,
    GameId.impostor => AppColors.lime,
  };

  String get highlightTag => switch (this) {
    GameId.whosThat => 'Secret voting',
    GameId.dareRoulette => 'Spin the bottle',
    GameId.impostor => 'Social deduction',
  };
}

/// Distinctive card showing a game's custom emblem, title, tagline, and
/// optional details or selection state.
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.game,
    this.onTap,
    this.showDetails = false,
    this.selected,
  });

  final GameDefinition game;
  final VoidCallback? onTap;
  final bool showDetails;

  /// When non-null, renders the card as a mutually-exclusive selectable option.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final muted = scheme.onSurfaceVariant;
    final isSelected = selected ?? false;
    final accent = game.id.accent;

    final card = TactilePress(
      enabled: onTap != null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: isSelected
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: isSelected ? accent : scheme.outline.withValues(alpha: 0.85),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.card),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap == null
                ? null
                : () {
                    AppFeedbackScope.maybeRead(context)?.playSelect();
                    onTap!();
                  },
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GameEmblem(gameId: game.id, size: 54),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(game.title, style: textTheme.titleMedium),
                            const SizedBox(height: 3),
                            Text(
                              game.tagline,
                              style: textTheme.bodySmall?.copyWith(
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      if (selected != null)
                        Icon(
                          isSelected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: isSelected ? accent : muted,
                        )
                      else if (onTap != null)
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16,
                          color: muted,
                        ),
                    ],
                  ),
                  if (showDetails) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(game.summary, style: textTheme.bodyMedium),
                    const SizedBox(height: AppSpacing.md),
                    for (final (index, step) in game.howItWorks.indexed)
                      _HowItWorksStep(number: index + 1, text: step),
                  ],
                  const SizedBox(height: AppSpacing.sm + 4),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs + 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!game.isPlayable)
                        const StatusBadge(label: 'In development'),
                      _GameTagPill(label: game.id.highlightTag, accent: accent),
                      Text(
                        '${game.minPlayers}–${game.maxPlayers} players',
                        style: textTheme.bodySmall?.copyWith(color: muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (selected == null) return card;
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: card,
    );
  }
}

class _GameTagPill extends StatelessWidget {
  const _GameTagPill({required this.label, required this.accent});

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs - 1,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: accent,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _HowItWorksStep extends StatelessWidget {
  const _HowItWorksStep({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '$number.',
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(child: Text(text, style: textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
