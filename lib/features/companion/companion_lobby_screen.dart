import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_feedback_scope.dart';
import '../../app/companion_session_controller.dart';
import '../../app/companion_session_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/ambient_backdrop.dart';
import '../../core/widgets/app_state_views.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/game_emblem.dart';
import '../../core/widgets/player_avatar.dart';
import '../../core/widgets/tactile_press.dart';
import '../../data/local/game_catalog.dart';
import '../../domain/companion/companion_models.dart';
import '../../domain/models/dare_category.dart';
import '../../domain/models/game_definition.dart';
import '../../domain/models/party_mood.dart';
import '../../domain/models/party_rules.dart';
import 'gameplay/companion_dare_roulette_view.dart';
import 'gameplay/companion_impostor_view.dart';
import 'gameplay/companion_whos_that_view.dart';

/// Unified live Companion-Phone Room screen: renders the shared Room Lobby
/// while waiting and seamlessly switches to synchronized per-device gameplay
/// when the host starts any of the three games.
class CompanionLobbyScreen extends StatelessWidget {
  const CompanionLobbyScreen({super.key});

  Future<void> _confirmLeaveOrClose(
    BuildContext context,
    CompanionSessionController controller,
    bool isHost,
  ) async {
    AppFeedbackScope.maybeRead(context)?.playButtonTap();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isHost ? 'Close this room?' : 'Leave this room?'),
        content: Text(
          isHost ? 'Closing the room disconnects everyone else on this Wi-Fi.' : 'You can rejoin from the lobby if the host keeps the room open.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(isHost ? 'Close room' : 'Leave'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await controller.leaveOrCloseRoom();
      if (context.mounted) context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = CompanionSessionScope.of(context);
    final snapshot = controller.snapshot;

    if (snapshot == null) {
      return AmbientBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: const Text('Companion Room')),
          body: ContentWidth(
            child: controller.status == CompanionConnectionStatus.connecting
                ? AppLoadingState(
                    message: controller.statusMessage ?? 'Connecting...',
                  )
                : AppErrorState(
                    title: 'Room closed',
                    message:
                        controller.statusMessage ??
                        'You are no longer connected to a companion room.',
                    retryLabel: 'Back to home',
                    onRetry: () => context.go(AppRoutes.home),
                  ),
          ),
        ),
      );
    }

    final isPlaying =
        snapshot.phase == CompanionRoomPhase.playing &&
        snapshot.gameState != null;
    final isHost = snapshot.isViewerHost;
    final selectedGame = gameById(snapshot.selectedGameId);
    final accent = switch (snapshot.selectedGameId) {
      GameId.whosThat => AppColors.electricPurple,
      GameId.dareRoulette => AppColors.coral,
      GameId.impostor => AppColors.lime,
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _confirmLeaveOrClose(context, controller, isHost);
      },
      child: AmbientBackdrop(
        accentColor: accent,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            leading: IconButton(
              tooltip: isHost ? 'Close room' : 'Leave room',
              onPressed: () =>
                  _confirmLeaveOrClose(context, controller, isHost),
              icon: const Icon(Icons.close_rounded),
            ),
            title: Text(
              isPlaying ? selectedGame.title : 'Room ${snapshot.roomCode}',
            ),
            actions: [
              if (isPlaying && isHost)
                TextButton(
                  onPressed: controller.returnToLobby,
                  child: const Text('Lobby'),
                ),
            ],
          ),
          body: ContentWidth(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                AppSpacing.xl,
              ),
              children: [
                if (controller.status ==
                    CompanionConnectionStatus.reconnecting) ...[
                  _StatusBanner(
                    color: AppColors.coral,
                    icon: Icons.wifi_find_rounded,
                    text:
                        controller.statusMessage ??
                        'Reconnecting to room host...',
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (controller.transientError != null) ...[
                  _StatusBanner(
                    color: AppColors.coral,
                    icon: Icons.info_outline_rounded,
                    text: controller.transientError!,
                    onDismiss: controller.clearTransientError,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (isPlaying)
                  _buildGameplayBody(controller, snapshot)
                else
                  _CompanionLobbyBody(
                    snapshot: snapshot,
                    controller: controller,
                  ),
              ],
            ),
          ),
          bottomNavigationBar: (!isPlaying && isHost)
              ? SafeArea(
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
                            enabled: snapshot.canStartGame,
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                key: const Key('companion-start-game-button'),
                                onPressed: snapshot.canStartGame
                                    ? () {
                                        AppFeedbackScope.maybeRead(context)
                                            ?.playButtonTap();
                                        controller.startGame();
                                      }
                                    : null,
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: Text(
                                  'START ${selectedGame.title.toUpperCase()}',
                                ),
                              ),
                            ),
                          ),
                          if (!snapshot.canStartGame) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Need ${PartyRules.minPlayers}–${PartyRules.maxPlayers} players to start (${snapshot.members.length} joined).',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildGameplayBody(
    CompanionSessionController controller,
    CompanionRoomSnapshot snapshot,
  ) {
    final state = snapshot.gameState!;
    final kind = state['kind'] as String;
    return switch (kind) {
      'whosThat' => CompanionWhosThatView(
        snapshot: snapshot,
        state: state,
        onAction: controller.sendGameAction,
        onBackToLobby: controller.returnToLobby,
      ),
      'dareRoulette' => CompanionDareRouletteView(
        snapshot: snapshot,
        state: state,
        onAction: controller.sendGameAction,
        onBackToLobby: controller.returnToLobby,
      ),
      'impostor' => CompanionImpostorView(
        snapshot: snapshot,
        state: state,
        onAction: controller.sendGameAction,
        onBackToLobby: controller.returnToLobby,
      ),
      _ => const AppEmptyState(
        icon: Icons.videogame_asset_off_rounded,
        title: 'Unsupported game state',
        message: 'Ask the host to return to the room lobby.',
      ),
    };
  }
}

class _CompanionLobbyBody extends StatelessWidget {
  const _CompanionLobbyBody({required this.snapshot, required this.controller});

  final CompanionRoomSnapshot snapshot;
  final CompanionSessionController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isHost = snapshot.isViewerHost;
    final joinSummary =
        'LAFDA LAB Room · Code: ${snapshot.roomCode} · '
        'Host IP: ${snapshot.hostAddress}:${snapshot.port}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Room code & LAN address invite card.
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: AppColors.lime.withValues(alpha: 0.72),
              width: 1.6,
            ),
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PRIVATE WI-FI ROOM CODE',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.lime,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      snapshot.roomCode,
                      key: const Key('companion-room-code-display'),
                      style: theme.textTheme.displayMedium?.copyWith(
                        letterSpacing: 6,
                        color: AppColors.warmCream,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: joinSummary));
                      AppFeedbackScope.maybeRead(context)?.playSelect();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Room code & Wi-Fi IP copied!'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Same Wi-Fi / Hotspot · ${snapshot.hostAddress}:${snapshot.port}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Connected crew roster with presence & host controls.
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CREW IN ROOM (${snapshot.members.length}/${PartyRules.maxPlayers})',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final member in snapshot.members)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: PlayerAvatar(
                      nickname: member.player.nickname,
                      avatarIndex: member.player.avatarIndex,
                      size: 40,
                      highlighted: member.isHost,
                    ),
                    title: Text(
                      '${member.player.nickname}'
                      '${member.player.id == snapshot.viewerPlayerId ? ' (You)' : ''}',
                    ),
                    subtitle: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: member.isConnected
                                ? AppColors.lime
                                : AppColors.coral,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          member.isHost
                              ? 'Host · ${member.isConnected ? 'Online' : 'Reconnecting'}'
                              : (member.isConnected
                                    ? 'Online'
                                    : 'Reconnecting...'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    trailing: (isHost && !member.isHost)
                        ? IconButton(
                            tooltip: 'Remove player',
                            onPressed: () =>
                                controller.kickPlayer(member.player.id),
                            icon: const Icon(Icons.person_remove_outlined),
                          )
                        : null,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Game picker (interactive for Host, live preview for Guests).
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isHost ? 'CHOOSE GAME' : 'SELECTED GAME',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final game in gameCatalog)
                  ListTile(
                    key: Key('companion-game-${game.id.name}'),
                    contentPadding: EdgeInsets.zero,
                    leading: GameEmblem(gameId: game.id, size: 42),
                    title: Text(game.title),
                    subtitle: Text(
                      game.tagline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Icon(
                      snapshot.selectedGameId == game.id
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: snapshot.selectedGameId == game.id
                          ? AppColors.lime
                          : scheme.onSurfaceVariant,
                    ),
                    onTap: isHost
                        ? () {
                            AppFeedbackScope.maybeRead(context)?.playSelect();
                            controller.updateConfig(gameId: game.id);
                          }
                        : null,
                  ),
                const Divider(),
                const SizedBox(height: AppSpacing.xs),
                if (snapshot.selectedGameId == GameId.dareRoulette) ...[
                  Text(
                    'DARE CATEGORY',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final cat in DareCategory.values)
                        ChoiceChip(
                          selected: snapshot.dareCategory == cat,
                          label: Text(cat.label),
                          onSelected: isHost
                              ? (_) =>
                                    controller.updateConfig(dareCategory: cat)
                              : null,
                        ),
                    ],
                  ),
                ] else ...[
                  Text(
                    'PARTY VIBE',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final mood in PartyMood.values)
                        ChoiceChip(
                          selected: snapshot.mood == mood,
                          label: Text(mood.label),
                          onSelected: isHost
                              ? (_) => controller.updateConfig(mood: mood)
                              : null,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),

        if (!isHost) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Waiting for ${snapshot.hostMember?.player.nickname ?? 'the host'} '
            'to start ${gameById(snapshot.selectedGameId).title}...',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.color,
    required this.icon,
    required this.text,
    this.onDismiss,
  });

  final Color color;
  final IconData icon;
  final String text;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.button),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text)),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
        ],
      ),
    );
  }
}
