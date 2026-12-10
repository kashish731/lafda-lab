import 'package:material_ui/material_ui.dart';

import '../../app/app_feedback_scope.dart';
import '../../domain/models/game_definition.dart';
import '../assets/app_assets.dart';
import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../theme/app_motion.dart';
import '../theme/app_spacing.dart';
import 'arcade_button.dart';
import 'stage_backdrop.dart';
import 'status_badge.dart';
import 'sticker_stamp.dart';
import 'tactile_press.dart';

/// Presentation-only visuals, key-art poster paths, and stage themes for each
/// of the three games.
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

  Color get ledgeColor => switch (this) {
    GameId.whosThat => AppColors.purpleLedge,
    GameId.dareRoulette => AppColors.coralLedge,
    GameId.impostor => const Color(0xFF1F2712),
  };

  Color get stampColor => switch (this) {
    GameId.whosThat => AppColors.lime,
    GameId.dareRoulette => AppColors.warmCream,
    GameId.impostor => AppColors.coral,
  };

  String get stampLabel => switch (this) {
    GameId.whosThat => 'ROAST VOTE',
    GameId.dareRoulette => 'SPIN & FATE',
    GameId.impostor => 'CLASSIFIED',
  };

  String get highlightTag => switch (this) {
    GameId.whosThat => 'Secret voting',
    GameId.dareRoulette => 'Spin the bottle',
    GameId.impostor => 'Social deduction',
  };

  String get secondaryMeta => switch (this) {
    GameId.whosThat => '5 rounds',
    GameId.dareRoulette => '4 heats',
    GameId.impostor => '24 packs',
  };

  String get posterAsset => switch (this) {
    GameId.whosThat => AppAssets.posterWhosThat,
    GameId.dareRoulette => AppAssets.posterDareRoulette,
    GameId.impostor => AppAssets.posterImpostor,
  };

  StageTheme get stageTheme => switch (this) {
    GameId.whosThat => StageTheme.studioShow,
    GameId.dareRoulette => StageTheme.darePit,
    GameId.impostor => StageTheme.impostorLab,
  };

  ArcadeTone get buttonTone => switch (this) {
    GameId.whosThat => ArcadeTone.purple,
    GameId.dareRoulette => ArcadeTone.coral,
    GameId.impostor => ArcadeTone.lime,
  };

  List<Color> get posterGradient => switch (this) {
    GameId.whosThat => AppGradients.whosThatPosterColors,
    GameId.dareRoulette => AppGradients.dareRoulettePosterColors,
    GameId.impostor => AppGradients.impostorPosterColors,
  };
}

/// Reusable full-bleed poster artwork strip with left-side dark scrim so bold
/// overlay lettering remains effortlessly legible.
class GamePosterArtwork extends StatelessWidget {
  const GamePosterArtwork({
    super.key,
    required this.gameId,
    this.scrimStrength = 0.88,
  });

  final GameId gameId;
  final double scrimStrength;

  @override
  Widget build(BuildContext context) {
    final gradient = gameId.posterGradient;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradient,
            ),
          ),
        ),
        ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Colors.transparent,
              Color(0x55FFFFFF),
              Color(0xD8FFFFFF),
              Colors.white,
            ],
            stops: [0.0, 0.28, 0.56, 0.78],
          ).createShader(rect),
          child: Image.asset(
            gameId.posterAsset,
            fit: BoxFit.cover,
            alignment: const Alignment(0.84, 0.0),
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        // Gradient scrim protecting left-aligned title and tagline text.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                gradient.first.withValues(alpha: scrimStrength),
                gradient.first.withValues(alpha: scrimStrength * 0.68),
                gradient.first.withValues(alpha: 0.14),
                Colors.transparent,
              ],
              stops: const [0.0, 0.36, 0.64, 1.0],
            ),
          ),
        ),
        // Subtle bottom vignette anchoring footer metadata strip.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                AppColors.obsidian.withValues(alpha: 0.74),
              ],
              stops: const [0.55, 1.0],
            ),
          ),
        ),
      ],
    );
  }
}

/// Arcade marquee poster card showcasing a game's full-bleed illustration,
/// tilted stamp tag, crisp readability scrim, glowing 3D edge depth, and play
/// or selection state.
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.game,
    this.onTap,
    this.showDetails = false,
    this.selected,
    this.compact = false,
  });

  final GameDefinition game;
  final VoidCallback? onTap;
  final bool showDetails;
  final bool compact;

  /// When non-null, renders the card as a mutually-exclusive selectable option.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final isSelectable = selected != null;
    final isSelected = selected ?? false;
    final dimmed = isSelectable && !isSelected;
    final accent = game.id.accent;
    final radius = BorderRadius.circular(AppRadius.card + 4);
    final bannerHeight = compact ? 132.0 : 164.0;

    final borderColor = isSelected
        ? accent
        : isSelectable
        ? accent.withValues(alpha: 0.36)
        : accent.withValues(alpha: 0.72);

    final card = TactilePress(
      enabled: onTap != null,
      child: AnimatedOpacity(
        duration: AppMotion.effectiveDuration(context, AppMotion.fast),
        opacity: dimmed ? 0.72 : 1.0,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: AnimatedContainer(
            duration: AppMotion.effectiveDuration(context, AppMotion.standard),
            curve: AppMotion.standardCurve,
            decoration: BoxDecoration(
              borderRadius: radius,
              color: const Color(0xFF181129),
              border: Border.all(
                color: borderColor,
                width: isSelected ? 2.4 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? game.id.ledgeColor
                      : const Color(0xCC090612),
                  offset: Offset(0, isSelected ? 5 : 4),
                  blurRadius: 0,
                ),
                BoxShadow(
                  color: accent.withValues(
                    alpha: isSelected ? 0.36 : (isSelectable ? 0.08 : 0.22),
                  ),
                  blurRadius: isSelected ? 26 : 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card + 2.5),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap == null
                      ? null
                      : () {
                          AppFeedbackScope.maybeRead(context)?.playSelect();
                          onTap!();
                        },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Full-bleed illustrated marquee banner.
                      SizedBox(
                        height: bannerHeight,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            GamePosterArtwork(gameId: game.id),
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      StickerStamp(
                                        label: game.id.stampLabel,
                                        backgroundColor: game.id.stampColor,
                                        fontSize: 10,
                                      ),
                                      const Spacer(),
                                      if (isSelectable)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.sm + 2,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? AppColors.lime
                                                : AppColors.obsidian.withValues(
                                                    alpha: 0.72,
                                                  ),
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.pill,
                                            ),
                                            border: Border.all(
                                              color: isSelected
                                                  ? AppColors.obsidian
                                                  : Colors.white.withValues(
                                                      alpha: 0.28,
                                                    ),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                isSelected
                                                    ? Icons.check_circle_rounded
                                                    : Icons
                                                          .radio_button_unchecked_rounded,
                                                size: 14,
                                                color: isSelected
                                                    ? AppColors.obsidian
                                                    : AppColors.warmCream,
                                              ),
                                              if (isSelected) ...[
                                                const SizedBox(width: 4),
                                                Text(
                                                  'LOCKED IN',
                                                  style: textTheme.labelSmall
                                                      ?.copyWith(
                                                        fontSize: 9.5,
                                                        color:
                                                            AppColors.obsidian,
                                                      ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                  const Spacer(),
                                  FractionallySizedBox(
                                    widthFactor: 0.64,
                                    alignment: Alignment.centerLeft,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          game.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style:
                                              (compact
                                                      ? textTheme.headlineSmall
                                                      : textTheme
                                                            .headlineMedium)
                                                  ?.copyWith(
                                                    color: AppColors.white,
                                                    shadows: const [
                                                      Shadow(
                                                        color: Color(
                                                          0xCC090612,
                                                        ),
                                                        offset: Offset(0, 2.5),
                                                        blurRadius: 6,
                                                      ),
                                                    ],
                                                  ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          game.tagline,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.bodySmall?.copyWith(
                                            color: AppColors.warmCream
                                                .withValues(alpha: 0.92),
                                            shadows: const [
                                              Shadow(
                                                color: Color(0xBB090612),
                                                offset: Offset(0, 1.5),
                                                blurRadius: 4,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Grounded arcade metadata footer rail.
                      Container(
                        color: AppColors.obsidian.withValues(alpha: 0.88),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm + 2,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.xs,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (!game.isPlayable)
                                    const StatusBadge(label: 'In development'),
                                  _GameTagPill(
                                    label: game.id.highlightTag,
                                    accent: accent,
                                  ),
                                  Text(
                                    '${game.minPlayers}–${game.maxPlayers} players · '
                                    '${game.id.secondaryMeta}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.mutedCream,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!isSelectable && onTap != null) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm + 4,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: game.id.stampColor,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: game.id.stampColor.withValues(
                                        alpha: 0.35,
                                      ),
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'PLAY',
                                      style: textTheme.labelSmall?.copyWith(
                                        fontSize: 10.5,
                                        color: AppColors.obsidian,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(
                                      Icons.play_arrow_rounded,
                                      size: 14,
                                      color: AppColors.obsidian,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (showDetails)
                        Container(
                          color: AppColors.surfacePurple.withValues(
                            alpha: 0.96,
                          ),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.md,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                game.summary,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.warmCream,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              for (final (index, step)
                                  in game.howItWorks.indexed)
                                _HowItWorksStep(
                                  number: index + 1,
                                  text: step,
                                  accent: accent,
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
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 1,
          vertical: 2.5,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: accent,
            fontWeight: FontWeight.w800,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }
}

class _HowItWorksStep extends StatelessWidget {
  const _HowItWorksStep({
    required this.number,
    required this.text,
    required this.accent,
  });

  final int number;
  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final fg = accent.computeLuminance() > 0.36
        ? AppColors.obsidian
        : AppColors.white;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(
              '$number',
              style: textTheme.labelSmall?.copyWith(color: fg, fontSize: 11.5),
            ),
          ),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                text,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.mutedCream,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
