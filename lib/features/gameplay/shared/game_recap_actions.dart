import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../app/night_recap_scope.dart';
import '../../../app/party_session_scope.dart';
import '../../../app/router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/arcade_button.dart';

/// Prompts for confirmation before clearing the active [PartySession] and
/// returning to the Home screen.
Future<void> confirmAndEndParty(BuildContext context) async {
  AppFeedbackScope.maybeRead(context)?.playButtonTap();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('End this party?'),
      content: const Text(
        'This returns to the home screen and clears the current crew roster.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Stay in party'),
        ),
        FilledButton(
          key: const Key('confirm-end-party-button'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('End party'),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    PartySessionScope.read(context).resetSession();
    context.go(AppRoutes.home);
  }
}

/// Unified end-of-game bottom bar shared across all three games:
/// glossy 3D Lime replay CTA + Back to lobby + confirmed End party.
class GameRecapActions extends StatelessWidget {
  const GameRecapActions({
    super.key,
    required this.playAgainLabel,
    required this.onPlayAgain,
    this.playAgainKey,
    this.onBackToLobby,
    this.onEndParty,
  });

  final String playAgainLabel;
  final VoidCallback onPlayAgain;
  final Key? playAgainKey;
  final VoidCallback? onBackToLobby;
  final VoidCallback? onEndParty;

  @override
  Widget build(BuildContext context) {
    final hasRecap = !(NightRecapScope.maybeOf(context)?.isEmpty ?? true);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ArcadeButton(
          buttonKey: playAgainKey,
          label: playAgainLabel,
          icon: Icons.replay_rounded,
          tone: ArcadeTone.lime,
          onPressed: () {
            AppFeedbackScope.maybeRead(context)?.playButtonTap();
            onPlayAgain();
          },
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceEvenly,
            spacing: AppSpacing.xs,
            children: [
              TextButton(
                key: const Key('recap-back-to-lobby-button'),
                onPressed: () {
                  AppFeedbackScope.maybeRead(context)?.playButtonTap();
                  if (onBackToLobby != null) {
                    onBackToLobby!();
                  } else {
                    context.go(AppRoutes.lobby);
                  }
                },
                child: const Text('Back to lobby'),
              ),
              if (hasRecap && GoRouter.maybeOf(context) != null)
                TextButton.icon(
                  key: const Key('recap-open-night-recap-button'),
                  onPressed: () {
                    AppFeedbackScope.maybeRead(context)?.playButtonTap();
                    context.push(AppRoutes.recap);
                  },
                  icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                  label: const Text('Night Recap'),
                ),
              TextButton(
                key: const Key('recap-end-party-button'),
                onPressed: onEndParty ?? () => confirmAndEndParty(context),
                child: const Text('End party'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
