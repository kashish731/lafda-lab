import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../app/party_session_scope.dart';
import '../../../app/router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tactile_press.dart';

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
/// primary replay CTA + Back to lobby + confirmed End party.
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TactilePress(
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: playAgainKey,
              onPressed: () {
                AppFeedbackScope.maybeRead(context)?.playButtonTap();
                onPlayAgain();
              },
              icon: const Icon(Icons.replay_rounded),
              label: Text(playAgainLabel),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: TextButton(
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
            ),
            Expanded(
              child: TextButton(
                key: const Key('recap-end-party-button'),
                onPressed: onEndParty ?? () => confirmAndEndParty(context),
                child: const Text('End party'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
