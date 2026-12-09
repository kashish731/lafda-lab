import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/models/dare_category.dart';
import '../../../domain/models/game_definition.dart';
import '../../../domain/models/party_mood.dart';

/// Curated home discovery mood shortcuts that filter games and pre-configure
/// the matching party vibe and recommended game.
enum HomeMoodPreset {
  unhinged(
    title: 'Unhinged',
    subtitle: 'Bold dares & big laughs',
    icon: Icons.bolt_rounded,
    accent: AppColors.coral,
    partyMood: PartyMood.chaotic,
    dareCategory: DareCategory.chaotic,
    featuredGame: GameId.dareRoulette,
    matchingGames: [GameId.dareRoulette, GameId.whosThat],
  ),
  roastMode(
    title: 'Roast Mode',
    subtitle: 'Cheeky friend votes',
    icon: Icons.local_fire_department_rounded,
    accent: AppColors.electricPurple,
    partyMood: PartyMood.cheeky,
    dareCategory: DareCategory.cheeky,
    featuredGame: GameId.whosThat,
    matchingGames: [GameId.whosThat, GameId.dareRoulette],
  ),
  brainGames(
    title: 'Brain Games',
    subtitle: 'Bluffs & sharp clues',
    icon: Icons.psychology_rounded,
    accent: AppColors.lime,
    partyMood: PartyMood.chill,
    dareCategory: DareCategory.funny,
    featuredGame: GameId.impostor,
    matchingGames: [GameId.impostor],
  ),
  spillTheTea(
    title: 'Spill the Tea',
    subtitle: 'Hot takes & wild picks',
    icon: Icons.local_cafe_rounded,
    accent: Color(0xFF56D4C8),
    partyMood: PartyMood.cheeky,
    dareCategory: DareCategory.funny,
    featuredGame: GameId.whosThat,
    matchingGames: [GameId.whosThat, GameId.impostor],
  );

  const HomeMoodPreset({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.partyMood,
    required this.dareCategory,
    required this.featuredGame,
    required this.matchingGames,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final PartyMood partyMood;
  final DareCategory dareCategory;
  final GameId featuredGame;
  final List<GameId> matchingGames;
}

/// Interactive 2×2 grid of mood discovery tiles.
class ExploreMoodsGrid extends StatelessWidget {
  const ExploreMoodsGrid({
    super.key,
    required this.selectedMood,
    required this.onSelectMood,
  });

  final HomeMoodPreset? selectedMood;
  final ValueChanged<HomeMoodPreset> onSelectMood;

  @override
  Widget build(BuildContext context) {
    final presets = HomeMoodPreset.values;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MoodTile(
                preset: presets[0],
                selected: selectedMood == presets[0],
                onTap: () => onSelectMood(presets[0]),
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 4),
            Expanded(
              child: _MoodTile(
                preset: presets[1],
                selected: selectedMood == presets[1],
                onTap: () => onSelectMood(presets[1]),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm + 4),
        Row(
          children: [
            Expanded(
              child: _MoodTile(
                preset: presets[2],
                selected: selectedMood == presets[2],
                onTap: () => onSelectMood(presets[2]),
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 4),
            Expanded(
              child: _MoodTile(
                preset: presets[3],
                selected: selectedMood == presets[3],
                onTap: () => onSelectMood(presets[3]),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MoodTile extends StatelessWidget {
  const _MoodTile({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final HomeMoodPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      child: TactilePress(
        child: AnimatedContainer(
          key: Key('home-mood-${preset.name}'),
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: selected
                ? preset.accent.withValues(alpha: 0.16)
                : scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: selected
                  ? preset.accent
                  : scheme.outline.withValues(alpha: 0.85),
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.card),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                AppFeedbackScope.maybeRead(context)?.playSelect();
                onTap();
              },
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: preset.accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Icon(
                            preset.icon,
                            size: 19,
                            color: preset.accent,
                          ),
                        ),
                        const Spacer(),
                        if (selected)
                          Icon(
                            Icons.check_circle_rounded,
                            size: 18,
                            color: preset.accent,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm + 4),
                    Text(
                      preset.title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      preset.subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
