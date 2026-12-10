import 'package:material_ui/material_ui.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/arcade_button.dart';
import '../../../core/widgets/game_card.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/sticker_stamp.dart';
import '../../../domain/models/game_definition.dart';
import '../../gameplay/dare_roulette/widgets/bottle_painter.dart';

/// Opens a tailored modal preview sheet styled to match [game]'s individual
/// entertainment world (tabletop bottle arena, live TV quiz stage, or
/// classified violet-noir dossier).
Future<void> showGameExperienceSheet({
  required BuildContext context,
  required GameDefinition game,
  required bool hasCrew,
  required VoidCallback onLaunch,
}) {
  final (bgColor, borderColor) = switch (game.id) {
    GameId.dareRoulette => (
      const Color(0xFF1A0918),
      AppColors.coral.withValues(alpha: 0.65),
    ),
    GameId.whosThat => (
      const Color(0xFF150E2F),
      AppColors.electricPurple.withValues(alpha: 0.72),
    ),
    GameId.impostor => (
      const Color(0xFF100B1D),
      const Color(0xFF9F7BFF).withValues(alpha: 0.68),
    ),
  };

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: bgColor,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheet + 6),
      ),
      side: BorderSide(color: borderColor, width: 1.5),
    ),
    builder: (sheetContext) => _GameExperienceSheetBody(
      game: game,
      hasCrew: hasCrew,
      onLaunch: () {
        Navigator.of(sheetContext).pop();
        onLaunch();
      },
    ),
  );
}

class _GameExperienceSheetBody extends StatelessWidget {
  const _GameExperienceSheetBody({
    required this.game,
    required this.hasCrew,
    required this.onLaunch,
  });

  final GameDefinition game;
  final bool hasCrew;
  final VoidCallback onLaunch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (accent, tone, ctaLabel, ctaIcon, specs) = switch (game.id) {
      GameId.dareRoulette => (
        AppColors.coral,
        ArcadeTone.coral,
        hasCrew ? 'SPIN IN LOBBY' : 'PLAY DARE ROULETTE',
        Icons.casino_rounded,
        const ['3–8 players', '4 heats', '1 reroll · Free skip'],
      ),
      GameId.whosThat => (
        AppColors.electricPurple,
        ArcadeTone.lime,
        hasCrew ? 'HOST IN LOBBY' : "PLAY WHO'S THAT?",
        Icons.how_to_vote_rounded,
        const ['3–8 players', '5 rounds', 'Anonymous votes'],
      ),
      GameId.impostor => (
        const Color(0xFF9F7BFF),
        ArcadeTone.purple,
        hasCrew ? 'INVESTIGATE IN LOBBY' : 'PLAY THE IMPOSTOR',
        Icons.search_rounded,
        const ['3–8 players', '24 word packs', '6-word final guess'],
      ),
    };

    return SafeArea(
      key: Key('game-preview-sheet-${game.id.name}'),
      top: false,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ThemedSheetHeader(game: game),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.md,
                AppSpacing.screen,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.xs + 3,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final spec in specs)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            spec,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11.4,
                              color: AppColors.warmCream,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    game.summary,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppColors.warmCream,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _GameSignatureHighlight(gameId: game.id),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    game.id == GameId.impostor
                        ? 'CASE PROCEDURE'
                        : game.id == GameId.whosThat
                        ? 'SHOW FORMAT'
                        : 'HOW A TURN PLAYS',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      letterSpacing: 1.15,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  for (final (i, step) in game.howItWorks.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(
                                game.id == GameId.impostor ? 6 : 99,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${i + 1}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: accent.computeLuminance() > 0.36
                                    ? AppColors.obsidian
                                    : AppColors.white,
                                fontSize: 11.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm + 4),
                          Expanded(
                            child: Text(
                              step,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.mutedCream,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  ArcadeButton(
                    buttonKey: Key('game-preview-launch-${game.id.name}'),
                    label: ctaLabel,
                    icon: ctaIcon,
                    tone: tone,
                    onPressed: onLaunch,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemedSheetHeader extends StatelessWidget {
  const _ThemedSheetHeader({required this.game});

  final GameDefinition game;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgAsset = switch (game.id) {
      GameId.dareRoulette => AppAssets.bgDarePit,
      GameId.whosThat => AppAssets.bgStudioShow,
      GameId.impostor => AppAssets.bgImpostorLab,
    };

    return SizedBox(
      height: 192,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GamePosterArtwork(gameId: game.id, scrimStrength: 0.72),
          Opacity(
            opacity: 0.32,
            child: Image.asset(
              bgAsset,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
          if (game.id == GameId.impostor)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xC81D113B),
                    Color(0x70100B1D),
                    Color(0xDD100B1D),
                  ],
                ),
              ),
            ),
          if (game.id == GameId.dareRoulette)
            Positioned(
              right: 26,
              top: 22,
              child: ExcludeSemantics(
                child: Transform.rotate(
                  angle: 0.42,
                  child: const SizedBox(
                    width: 48,
                    height: 144,
                    child: CustomPaint(
                      painter: PartyBottlePainter(isLanded: true),
                    ),
                  ),
                ),
              ),
            ),
          if (game.id == GameId.whosThat)
            const Positioned(
              right: 18,
              bottom: 18,
              child: ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PlayerAvatar(nickname: 'Star', avatarIndex: 2, size: 36),
                    SizedBox(width: 6),
                    PlayerAvatar(
                      nickname: 'Spark',
                      avatarIndex: 0,
                      size: 42,
                      highlighted: true,
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.48),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                StickerStamp(
                  label: game.id == GameId.impostor
                      ? 'CASE FILE #03 · CLASSIFIED'
                      : game.id.stampLabel,
                  backgroundColor: game.id == GameId.impostor
                      ? const Color(0xFF9F7BFF)
                      : game.id.stampColor,
                ),
                const SizedBox(height: AppSpacing.xs + 3),
                Text(
                  game.title,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontSize: 28,
                    color: AppColors.white,
                    shadows: AppShadows.displayTextDepth,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  game.tagline,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.warmCream.withValues(alpha: 0.9),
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

class _GameSignatureHighlight extends StatelessWidget {
  const _GameSignatureHighlight({required this.gameId});

  final GameId gameId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return switch (gameId) {
      GameId.dareRoulette => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.coral.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(AppRadius.card - 2),
          border: Border.all(color: AppColors.coral.withValues(alpha: 0.36)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.local_fire_department_rounded,
              color: AppColors.warmAmber,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Four vibe heats: Chill, Funny, Cheeky, and Chaotic — plus 3 face-down mystery cards every spin.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.warmCream,
                  height: 1.32,
                ),
              ),
            ),
          ],
        ),
      ),
      GameId.whosThat => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.electricPurple.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(AppRadius.card - 2),
          border: Border.all(color: AppColors.lime.withValues(alpha: 0.42)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.record_voice_over_rounded,
              color: AppColors.lime,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Concealed ballots only show group totals — never who voted for whom — followed by an optional quick defence.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.warmCream,
                  height: 1.32,
                ),
              ),
            ),
          ],
        ),
      ),
      GameId.impostor => Row(
        children: [
          Expanded(
            child: _DossierMiniBox(
              title: 'IF INNOCENT',
              body: 'See the secret word and blend sharp clues without giving it away.',
              accent: AppColors.arcadeMint,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: _DossierMiniBox(
              title: 'IF IMPOSTOR',
              body: 'Receive only a hint — bluff the table or nail the 6-word last guess.',
              accent: Color(0xFF9F7BFF),
            ),
          ),
        ],
      ),
    };
  }
}

class _DossierMiniBox extends StatelessWidget {
  const _DossierMiniBox({
    required this.title,
    required this.body,
    required this.accent,
  });

  final String title;
  final String body;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(10),
        border: Border(top: BorderSide(color: accent, width: 2.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 9.2,
              letterSpacing: 0.9,
              color: accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11.4,
              color: AppColors.warmCream.withValues(alpha: 0.88),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
