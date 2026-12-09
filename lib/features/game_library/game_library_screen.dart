import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_feedback_scope.dart';
import '../../app/party_session_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/ambient_backdrop.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/game_card.dart';
import '../../data/local/game_catalog.dart';

class GameLibraryScreen extends StatelessWidget {
  const GameLibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sessionController = PartySessionScope.of(context);
    final hasCrew = sessionController.session.canEnterLobby;

    return AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Games')),
        body: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.lg,
            ),
            children: [
              Text(
                'Three offline party games for 3–8 friends. Tap any game to '
                'pre-select it for your party.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final game in gameCatalog)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: GameCard(
                    game: game,
                    showDetails: true,
                    onTap: () {
                      sessionController.selectGame(game.id);
                      context.push(
                        hasCrew ? AppRoutes.lobby : AppRoutes.partySetup,
                      );
                    },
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
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    AppFeedbackScope.maybeRead(context)?.playButtonTap();
                    context.push(
                      hasCrew ? AppRoutes.lobby : AppRoutes.partySetup,
                    );
                  },
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: Text(hasCrew ? 'GO TO LOBBY' : 'START A PARTY'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
