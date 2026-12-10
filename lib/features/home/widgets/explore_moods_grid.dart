import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/assets/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_shadows.dart';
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
    vibeTag: 'WILD',
    icon: Icons.bolt_rounded,
    assetPath: AppAssets.moodUnhinged,
    accent: AppColors.coral,
    glowTint: Color(0xFFFFB26B),
    gradient: AppGradients.moodUnhingedColors,
    ledge: Color(0xFF6B1230),
    partyMood: PartyMood.chaotic,
    dareCategory: DareCategory.chaotic,
    featuredGame: GameId.dareRoulette,
    matchingGames: [GameId.dareRoulette, GameId.whosThat],
  ),
  roastMode(
    title: 'Roast Mode',
    subtitle: 'Cheeky friend votes',
    vibeTag: 'SPICY',
    icon: Icons.local_fire_department_rounded,
    assetPath: AppAssets.moodRoastMode,
    accent: AppColors.electricPurple,
    glowTint: AppColors.flaskMagenta,
    gradient: AppGradients.moodRoastModeColors,
    ledge: Color(0xFF2B1173),
    partyMood: PartyMood.cheeky,
    dareCategory: DareCategory.cheeky,
    featuredGame: GameId.whosThat,
    matchingGames: [GameId.whosThat, GameId.dareRoulette],
  ),
  brainGames(
    title: 'Brain Games',
    subtitle: 'Bluffs & sharp clues',
    vibeTag: 'CLEVER',
    icon: Icons.psychology_rounded,
    assetPath: AppAssets.moodBrainGames,
    accent: AppColors.lime,
    glowTint: AppColors.lime,
    gradient: AppGradients.moodBrainGamesColors,
    ledge: Color(0xFF0E1D27),
    partyMood: PartyMood.chill,
    dareCategory: DareCategory.funny,
    featuredGame: GameId.impostor,
    matchingGames: [GameId.impostor],
  ),
  spillTheTea(
    title: 'Spill the Tea',
    subtitle: 'Hot takes & wild picks',
    vibeTag: 'JUICY',
    icon: Icons.local_cafe_rounded,
    assetPath: AppAssets.moodSpillTheTea,
    accent: AppColors.arcadeMint,
    glowTint: Color(0xFF8FF7EC),
    gradient: AppGradients.moodSpillTheTeaColors,
    ledge: Color(0xFF0A2B3A),
    partyMood: PartyMood.cheeky,
    dareCategory: DareCategory.funny,
    featuredGame: GameId.whosThat,
    matchingGames: [GameId.whosThat, GameId.impostor],
  );

  const HomeMoodPreset({
    required this.title,
    required this.subtitle,
    required this.vibeTag,
    required this.icon,
    required this.assetPath,
    required this.accent,
    required this.glowTint,
    required this.gradient,
    required this.ledge,
    required this.partyMood,
    required this.dareCategory,
    required this.featuredGame,
    required this.matchingGames,
  });

  final String title;
  final String subtitle;
  final String vibeTag;
  final IconData icon;
  final String assetPath;
  final Color accent;
  final Color glowTint;
  final List<Color> gradient;
  final Color ledge;
  final PartyMood partyMood;
  final DareCategory dareCategory;
  final GameId featuredGame;
  final List<GameId> matchingGames;
}

/// Interactive 2×2 grid of collector-style neon-arcade mood bumper cards with
/// halftone sheen, floating top-right die-cut stickers, intensity tags, and
/// crisp active-focus selection contrast.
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
    final hasAnySelection = selectedMood != null;

    Widget tileFor(int index) {
      final preset = presets[index];
      final isSelected = selectedMood == preset;
      return Expanded(
        child: _MoodTile(
          preset: preset,
          selected: isSelected,
          dimmed: hasAnySelection && !isSelected,
          tiltAngle: index.isEven ? 0.06 : -0.06,
          onTap: () => onSelectMood(preset),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            tileFor(0),
            const SizedBox(width: AppSpacing.sm + 4),
            tileFor(1),
          ],
        ),
        const SizedBox(height: AppSpacing.sm + 4),
        Row(
          children: [
            tileFor(2),
            const SizedBox(width: AppSpacing.sm + 4),
            tileFor(3),
          ],
        ),
      ],
    );
  }
}

class _MoodTile extends StatefulWidget {
  const _MoodTile({
    required this.preset,
    required this.selected,
    required this.dimmed,
    required this.tiltAngle,
    required this.onTap,
  });

  final HomeMoodPreset preset;
  final bool selected;
  final bool dimmed;
  final double tiltAngle;
  final VoidCallback onTap;

  @override
  State<_MoodTile> createState() => _MoodTileState();
}

class _MoodTileState extends State<_MoodTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final preset = widget.preset;
    final selected = widget.selected;
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.card + 4);
    final fast = AppMotion.effectiveDuration(context, AppMotion.fast);

    return Semantics(
      button: true,
      selected: selected,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: TactilePress(
          child: AnimatedScale(
            scale: selected ? 1.022 : 1.0,
            duration: fast,
            curve: AppMotion.arcadeBounce,
            child: AnimatedOpacity(
              opacity: widget.dimmed ? 0.68 : 1.0,
              duration: fast,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: AnimatedContainer(
                  key: Key('home-mood-${preset.name}'),
                  duration: fast,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: AppGradients.moodTile(preset.gradient),
                    border: Border.all(
                      color: selected
                          ? AppColors.lime
                          : Colors.white.withValues(
                              alpha: _hovered ? 0.56 : 0.30,
                            ),
                      width: selected ? 2.5 : 1.25,
                    ),
                    boxShadow: [
                      ...AppShadows.moodTile(
                        ledge: preset.ledge,
                        accent: preset.accent,
                        selected: selected,
                        hovered: _hovered,
                      ),
                      if (selected)
                        AppShadows.neonGlow(
                          AppColors.lime,
                          alpha: 0.34,
                          blur: 14,
                          offset: Offset.zero,
                        ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.card + 2),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          AppFeedbackScope.maybeRead(context)?.playSelect();
                          widget.onTap();
                        },
                        child: SizedBox(
                          height: 122,
                          child: Stack(
                            children: [
                              // Crisp halftone dot accent across upper edge.
                              const Positioned.fill(
                                child: IgnorePointer(
                                  child: CustomPaint(
                                    painter: _TileHalftonePainter(),
                                  ),
                                ),
                              ),
                              // Diagonal inner gloss highlight strip.
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Colors.white.withValues(alpha: 0.16),
                                          Colors.transparent,
                                          AppColors.obsidian.withValues(
                                            alpha: 0.28,
                                          ),
                                        ],
                                        stops: const [0.0, 0.45, 1.0],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Focused radial glow orb illuminating the sticker.
                              Positioned(
                                top: -18,
                                right: -14,
                                child: IgnorePointer(
                                  child: Container(
                                    width: 102,
                                    height: 102,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          preset.glowTint.withValues(
                                            alpha: selected ? 0.52 : 0.34,
                                          ),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Enlarged tilted die-cut neon sticker top-right.
                              Positioned(
                                top: 6,
                                right: 6,
                                child: ExcludeSemantics(
                                  child: AnimatedRotation(
                                    turns: selected
                                        ? widget.tiltAngle * 0.35
                                        : widget.tiltAngle / 6.283,
                                    duration: fast,
                                    curve: AppMotion.arcadeBounce,
                                    child: SizedBox(
                                      width: 64,
                                      height: 64,
                                      child: Image.asset(
                                        preset.assetPath,
                                        fit: BoxFit.contain,
                                        filterQuality: FilterQuality.medium,
                                        errorBuilder: (_, _, _) => Icon(
                                          preset.icon,
                                          size: 38,
                                          color: Colors.white.withValues(
                                            alpha: 0.9,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Foreground kicker chip + strong bottom label block.
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.sm + 5,
                                  AppSpacing.sm + 3,
                                  AppSpacing.sm + 4,
                                  AppSpacing.sm + 4,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppColors.lime
                                            : AppColors.obsidian.withValues(
                                                alpha: 0.44,
                                              ),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.pill,
                                        ),
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.obsidian
                                              : Colors.white.withValues(
                                                  alpha: 0.24,
                                                ),
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (selected) ...[
                                            const Icon(
                                              Icons.check_rounded,
                                              size: 11,
                                              color: AppColors.obsidian,
                                            ),
                                            const SizedBox(width: 2.5),
                                          ],
                                          Text(
                                            selected
                                                ? 'ACTIVE'
                                                : preset.vibeTag,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  fontSize: 9.2,
                                                  letterSpacing: 0.8,
                                                  color: selected
                                                      ? AppColors.obsidian
                                                      : AppColors.warmCream,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      preset.title,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontSize: 16.5,
                                            color: AppColors.white,
                                            shadows: AppShadows.tileTitleDepth,
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 1.5),
                                    Text(
                                      preset.subtitle,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: AppColors.warmCream
                                                .withValues(alpha: 0.90),
                                            fontSize: 11.6,
                                            height: 1.2,
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TileHalftonePainter extends CustomPainter {
  const _TileHalftonePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 11.0;
    final paint = Paint();
    for (double y = 7; y < size.height * 0.56; y += gap) {
      final fade = (1.0 - y / (size.height * 0.56)).clamp(0.0, 1.0);
      paint.color = Colors.white.withValues(alpha: 0.11 * fade);
      for (double x = size.width * 0.42; x < size.width; x += gap) {
        final xFade = ((x - size.width * 0.42) / (size.width * 0.58)).clamp(
          0.0,
          1.0,
        );
        canvas.drawCircle(Offset(x, y), 1.15 * fade * xFade + 0.35, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
