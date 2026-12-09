import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_feedback_scope.dart';
import '../../app/party_session_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/ambient_backdrop.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/game_card.dart';
import '../../core/widgets/player_chip.dart';
import '../../core/widgets/tactile_press.dart';
import '../../data/local/game_catalog.dart';
import '../../domain/models/dare_category.dart';
import '../../domain/models/game_definition.dart';
import '../../domain/models/party_mood.dart';
import '../../domain/models/player.dart';
import 'widgets/mood_option_card.dart';

class LobbyScreen extends StatelessWidget {
  const LobbyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = PartySessionScope.of(context);
    final session = controller.session;
    final players = session.roster.players;
    final isDareRoulette = session.selectedGameId == GameId.dareRoulette;

    return AmbientBackdrop(
      accentColor: session.selectedGameId.accent,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Party lobby')),
        body: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.lg,
            ),
            children: [
              _CrewSummaryCard(
                players: players,
                hostPlayerId: session.hostPlayer?.id,
                onEditPlayers: () {
                  AppFeedbackScope.maybeRead(context)?.playButtonTap();
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.partySetup);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              const _LobbySectionTitle('Pick a game'),
              const SizedBox(height: AppSpacing.md),
              for (final game in gameCatalog)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
                  child: GameCard(
                    key: Key('lobby-game-${game.id.name}'),
                    game: game,
                    selected: session.selectedGameId == game.id,
                    onTap: () => controller.selectGame(game.id),
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              _LobbySectionTitle(
                isDareRoulette ? 'Pick dare category' : 'Set the vibe',
              ),
              const SizedBox(height: AppSpacing.md),
              if (isDareRoulette)
                for (final category in DareCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
                    child: DareCategoryCard(
                      key: Key('lobby-dare-category-${category.name}'),
                      category: category,
                      selected: session.dareCategory == category,
                      onSelected: () => controller.selectDareCategory(category),
                    ),
                  )
              else
                for (final mood in PartyMood.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
                    child: MoodOptionCard(
                      key: Key('lobby-mood-${mood.name}'),
                      mood: mood,
                      selected: session.mood == mood,
                      onSelected: () => controller.selectMood(mood),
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
              child: TactilePress(
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      AppFeedbackScope.maybeRead(context)?.playButtonTap();
                      context.push(AppRoutes.instructions);
                    },
                    icon: const Icon(Icons.menu_book_rounded),
                    label: const Text('Next: How to play'),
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

class _LobbySectionTitle extends StatelessWidget {
  const _LobbySectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Theme.of(context).textTheme.headlineSmall);
  }
}

class _CrewSummaryCard extends StatelessWidget {
  const _CrewSummaryCard({
    required this.players,
    required this.hostPlayerId,
    required this.onEditPlayers,
  });

  final List<Player> players;
  final String? hostPlayerId;
  final VoidCallback onEditPlayers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Tonight's crew · ${players.length}",
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.lime,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Pass the Phone · Offline',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onEditPlayers,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final (index, player) in players.indexed)
                  PlayerChip(
                    player: player,
                    index: index,
                    isHost: player.id == hostPlayerId,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
