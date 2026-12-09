import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_feedback_scope.dart';
import '../../app/party_session_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/ambient_backdrop.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/game_card.dart';
import '../../core/widgets/game_emblem.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/tactile_press.dart';
import '../../data/local/game_catalog.dart';
import '../../domain/models/game_definition.dart';

class GameInstructionsScreen extends StatelessWidget {
  const GameInstructionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = PartySessionScope.of(context).session;
    final game = gameById(session.selectedGameId);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final vibePillLabel = game.id == GameId.dareRoulette
        ? '${session.dareCategory.label} dares'
        : '${session.mood.label} vibe';

    return AmbientBackdrop(
      accentColor: game.id.accent,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('How to play')),
        body: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.lg,
            ),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GameEmblem(gameId: game.id, size: 60),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  game.title,
                                  style: theme.textTheme.headlineSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  game.tagline,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(game.summary, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (!game.isPlayable)
                            const StatusBadge(label: 'In development'),
                          const _MetaPill(label: 'Pass the Phone'),
                          _MetaPill(label: '${session.roster.count} players'),
                          _MetaPill(label: vibePillLabel),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Quick rules', style: theme.textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (index, step) in game.howItWorks.indexed)
                        Padding(
                          padding: EdgeInsets.only(
                            bottom: index == game.howItWorks.length - 1
                                ? 0
                                : AppSpacing.md,
                          ),
                          child: _InstructionStepRow(
                            number: index + 1,
                            text: step,
                            accent: game.id.accent,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('House rules', style: theme.textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.md),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      _HouseRuleRow(
                        icon: Icons.skip_next_rounded,
                        text:
                            'Every prompt or challenge can be skipped — zero '
                            'pressure, zero explanations needed.',
                      ),
                      SizedBox(height: AppSpacing.md),
                      _HouseRuleRow(
                        icon: Icons.visibility_off_outlined,
                        text:
                            'Keep private votes and secret roles hidden before '
                            'handing the phone to the next friend.',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: ContentWidth(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TactilePress(
                    enabled: game.isPlayable,
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: game.isPlayable
                            ? () {
                                AppFeedbackScope.maybeRead(context)
                                    ?.playButtonTap();
                                context.go(playRouteForGame(game.id));
                              }
                            : null,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Start Round 1'),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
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
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _InstructionStepRow extends StatelessWidget {
  const _InstructionStepRow({
    required this.number,
    required this.text,
    required this.accent,
  });

  final int number;
  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = accent.computeLuminance() > 0.34
        ? theme.colorScheme.onSecondary
        : theme.colorScheme.onPrimary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: accent,
          child: Text(
            '$number',
            style: TextStyle(
              color: fg,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(text, style: theme.textTheme.bodyLarge),
          ),
        ),
      ],
    );
  }
}

class _HouseRuleRow extends StatelessWidget {
  const _HouseRuleRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: scheme.tertiary),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}
