import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_feedback_scope.dart';
import '../../app/party_session_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/arcade_button.dart';
import '../../core/widgets/arcade_surface.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/game_card.dart';
import '../../core/widgets/stage_backdrop.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/sticker_stamp.dart';
import '../../data/local/game_catalog.dart';
import '../../domain/models/game_definition.dart';

class GameInstructionsScreen extends StatelessWidget {
  const GameInstructionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = PartySessionScope.of(context).session;
    final game = gameById(session.selectedGameId);
    final theme = Theme.of(context);
    final accent = game.id.accent;
    final vibePillLabel = game.id == GameId.dareRoulette
        ? '${session.dareCategory.label} dares'
        : '${session.mood.label} vibe';

    return StageBackdrop(
      stage: game.id.stageTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('How to play')),
        body: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.xs,
              AppSpacing.screen,
              AppSpacing.lg,
            ),
            children: [
              // Mini hero poster briefing header.
              ArcadeSurface(
                accentColor: accent,
                borderWidth: 1.8,
                glowAlpha: 0.24,
                radius: AppRadius.card + 4,
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 158,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          GamePosterArtwork(
                            gameId: game.id,
                            scrimStrength: 0.84,
                          ),
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                StickerStamp(
                                  label: game.id.stampLabel,
                                  backgroundColor: game.id.stampColor,
                                ),
                                const SizedBox(height: AppSpacing.xs + 2),
                                Text(
                                  game.title,
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(color: AppColors.white),
                                ),
                                Text(
                                  game.tagline,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.warmCream.withValues(
                                      alpha: 0.9,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(game.summary, style: theme.textTheme.bodyMedium),
                          const SizedBox(height: AppSpacing.sm + 4),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs + 2,
                            children: [
                              if (!game.isPlayable)
                                const StatusBadge(label: 'In development'),
                              const _MetaPill(
                                icon: Icons.smartphone_rounded,
                                label: 'Pass the Phone',
                              ),
                              _MetaPill(
                                icon: Icons.groups_rounded,
                                label: '${session.roster.count} players',
                              ),
                              _MetaPill(
                                icon: Icons.bolt_rounded,
                                label: vibePillLabel,
                                accent: accent,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              Text('Quick rules', style: theme.textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.sm + 4),
              ArcadeSurface(
                padding: const EdgeInsets.all(AppSpacing.md + 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (index, step) in game.howItWorks.indexed)
                      _ConnectedStepRow(
                        number: index + 1,
                        text: step,
                        accent: accent,
                        isLast: index == game.howItWorks.length - 1,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Compact single-strip house rules pill bar.
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm + 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.obsidian.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(AppRadius.button + 2),
                  border: Border.all(
                    color: AppColors.lime.withValues(alpha: 0.35),
                  ),
                ),
                child: Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs + 2,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.skip_next_rounded,
                          size: 18,
                          color: AppColors.lime,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Skip anytime · zero drama',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.warmCream,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.visibility_off_outlined,
                          size: 17,
                          color: AppColors.lime,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Keep votes & roles private',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.warmCream,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.obsidian.withValues(alpha: 0.8),
            border: Border(
              top: BorderSide(color: accent.withValues(alpha: 0.42)),
            ),
          ),
          child: SafeArea(
            child: ContentWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.sm + 2,
                  AppSpacing.screen,
                  AppSpacing.sm,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ArcadeButton(
                      label: 'Start Round 1',
                      icon: Icons.play_arrow_rounded,
                      tone: game.id.buttonTone,
                      height: 58,
                      onPressed: game.isPlayable
                          ? () {
                              AppFeedbackScope.maybeRead(context)?.playReveal();
                              context.go(playRouteForGame(game.id));
                            }
                          : null,
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () {
                          AppFeedbackScope.maybeRead(context)?.playButtonTap();
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.lobby);
                          }
                        },
                        child: const Text('Change game or vibe'),
                      ),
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

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label, this.accent});

  final IconData icon;
  final String label;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tint = accent ?? AppColors.warmCream;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent != null
            ? accent!.withValues(alpha: 0.16)
            : AppColors.obsidian.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: accent != null
              ? accent!.withValues(alpha: 0.58)
              : AppColors.outlineBright.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: 4,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: tint),
            const SizedBox(width: 5),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: tint,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectedStepRow extends StatelessWidget {
  const _ConnectedStepRow({
    required this.number,
    required this.text,
    required this.accent,
    required this.isLast,
  });

  final int number;
  final String text;
  final Color accent;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = accent.computeLuminance() > 0.36
        ? AppColors.obsidian
        : AppColors.white;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.42),
                      blurRadius: 10,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  '$number',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: fg,
                    fontSize: 13.5,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2.5,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: 4,
                bottom: isLast ? 0 : AppSpacing.md + 2,
              ),
              child: Text(text, style: theme.textTheme.bodyLarge),
            ),
          ),
        ],
      ),
    );
  }
}
