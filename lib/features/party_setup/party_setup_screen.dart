import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_feedback_scope.dart';
import '../../app/party_session_controller.dart';
import '../../app/party_session_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/ambient_backdrop.dart';
import '../../core/widgets/arcade_button.dart';
import '../../core/widgets/arcade_surface.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/player_avatar.dart';
import '../../core/widgets/tactile_press.dart';
import '../../domain/models/party_rules.dart';
import '../../domain/models/play_mode.dart';
import '../../domain/models/player.dart';
import '../../domain/models/player_roster.dart';
import 'widgets/nickname_input.dart';
import 'widgets/play_mode_option.dart';
import 'widgets/player_edit_sheet.dart';
import 'widgets/player_list.dart';

/// User-facing copy for nickname validation issues.
String nicknameIssueMessage(NicknameIssue issue) => switch (issue) {
  NicknameIssue.empty => 'Type a nickname first.',
  NicknameIssue.tooLong =>
    'Keep it short: ${PartyRules.maxNicknameLength} characters max.',
  NicknameIssue.duplicate =>
    'That nickname is taken. Try adding an initial or an emoji.',
  NicknameIssue.rosterFull =>
    'The party is full: ${PartyRules.maxPlayers} players max.',
};

/// User-facing summary of where the roster stands against the 3–8 rule.
String rosterStatusMessage(PlayerRoster roster) {
  if (roster.isFull) {
    return 'Full house: ${PartyRules.maxPlayers} players. '
        'Remove someone to add another.';
  }
  if (roster.isValid) return '${roster.count} players ready. Nice crew.';
  final needed = roster.playersNeeded;
  return 'Add $needed more player${needed == 1 ? '' : 's'} to get going '
      '(${PartyRules.minPlayers}–${PartyRules.maxPlayers} players).';
}

class PartySetupScreen extends StatefulWidget {
  const PartySetupScreen({super.key});

  @override
  State<PartySetupScreen> createState() => _PartySetupScreenState();
}

class _PartySetupScreenState extends State<PartySetupScreen> {
  final _nicknameController = TextEditingController();
  final _nicknameFocus = FocusNode();
  NicknameIssue? _issue;
  int? _draftAvatarIndex;
  Player? _lastRemoved;

  @override
  void dispose() {
    _nicknameController.dispose();
    _nicknameFocus.dispose();
    super.dispose();
  }

  void _addPlayer(PartySessionController controller) {
    final issue = controller.addPlayer(
      _nicknameController.text,
      avatarIndex: _draftAvatarIndex,
    );
    setState(() {
      _issue = issue;
      if (issue == null) {
        _draftAvatarIndex = null;
        _lastRemoved = null;
      }
    });
    if (issue != null) return;
    AppFeedbackScope.maybeRead(context)?.playSelect();
    _nicknameController.clear();
    if (controller.roster.isFull) _nicknameFocus.unfocus();
  }

  void _removePlayer(PartySessionController controller, Player player) {
    controller.removePlayer(player.id);
    setState(() {
      _issue = null;
      _lastRemoved = player;
    });
  }

  void _undoRemove(PartySessionController controller) {
    final removed = _lastRemoved;
    if (removed == null) return;
    controller.addPlayer(removed.nickname, avatarIndex: removed.avatarIndex);
    AppFeedbackScope.maybeRead(context)?.playSelect();
    setState(() {
      _lastRemoved = null;
      _issue = null;
    });
  }

  void _pickDraftAvatar(int currentAvatar) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.xs,
            AppSpacing.screen,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PlayerAvatar(
                    nickname: _nicknameController.text,
                    avatarIndex: currentAvatar,
                    size: 40,
                    highlighted: true,
                  ),
                  const SizedBox(width: AppSpacing.sm + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pick an avatar',
                          style: Theme.of(sheetContext).textTheme.headlineSmall,
                        ),
                        Text(
                          'Selected: ${playerAvatarNames[currentAvatar % playerAvatarNames.length]}',
                          style: Theme.of(sheetContext).textTheme.bodySmall
                              ?.copyWith(color: AppColors.mutedCream),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AvatarPickerGrid(
                selectedIndex: currentAvatar,
                nicknamePreview: _nicknameController.text,
                onSelect: (index) {
                  setState(() => _draftAvatarIndex = index);
                  Navigator.of(sheetContext).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editPlayer(PartySessionController controller, Player player) {
    showEditPlayerSheet(
      context: context,
      player: player,
      isHost: controller.session.isHost(player.id),
      issueMessage: nicknameIssueMessage,
      onSave: (rawName, avatarIndex) => controller.updatePlayer(
        playerId: player.id,
        rawNickname: rawName,
        avatarIndex: avatarIndex,
      ),
      onMakeHost: () => controller.setHost(player.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = PartySessionScope.of(context);
    final session = controller.session;
    final roster = session.roster;
    final draftAvatar =
        _draftAvatarIndex ?? controller.nextSuggestedAvatarIndex();

    return AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Start a party')),
        body: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.lg,
            ),
            children: [
              const _SectionTitle('How are you playing?'),
              const SizedBox(height: AppSpacing.md),
              for (final mode in PlayMode.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
                  child: PlayModeOption(
                    key: Key('play-mode-${mode.name}'),
                    mode: mode,
                    selected: session.playMode == mode,
                    onSelected: () => controller.selectPlayMode(mode),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              if (session.playMode == PlayMode.everyoneHasAPhone)
                _CompanionModePanel(
                  onHostRoom: () {
                    AppFeedbackScope.maybeRead(context)?.playButtonTap();
                    context.push(AppRoutes.companionHost);
                  },
                  onJoinRoom: () {
                    AppFeedbackScope.maybeRead(context)?.playButtonTap();
                    context.push(AppRoutes.companionJoin);
                  },
                )
              else ...[
                _PlayersHeader(count: roster.count),
                const SizedBox(height: AppSpacing.md),
                ArcadeSurface(
                  accentColor: playerAvatarColor(draftAvatar),
                  borderWidth: 1.4,
                  glowAlpha: roster.isFull ? 0.0 : 0.14,
                  padding: const EdgeInsets.all(AppSpacing.md - 2),
                  child: NicknameInput(
                    controller: _nicknameController,
                    focusNode: _nicknameFocus,
                    enabled: !roster.isFull,
                    avatarIndex: draftAvatar,
                    onTapAvatar: () => _pickDraftAvatar(draftAvatar),
                    onQuickSelectAvatar: (index) =>
                        setState(() => _draftAvatarIndex = index),
                    errorText: _issue == null
                        ? null
                        : nicknameIssueMessage(_issue!),
                    onSubmit: () => _addPlayer(controller),
                  ),
                ),
                AnimatedSize(
                  duration: AppMotion.effectiveDuration(
                    context,
                    AppMotion.fast,
                  ),
                  curve: AppMotion.standardCurve,
                  child: _lastRemoved == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: _RemovedFeedbackBanner(
                            nickname: _lastRemoved!.nickname,
                            onUndo: roster.isFull
                                ? null
                                : () => _undoRemove(controller),
                          ),
                        ),
                ),
                const SizedBox(height: AppSpacing.md),
                PlayerList(
                  players: roster.players,
                  hostPlayerId: session.hostPlayer?.id,
                  onEdit: (player) => _editPlayer(controller, player),
                  onRemove: (player) => _removePlayer(controller, player),
                ),
                const SizedBox(height: AppSpacing.md - 2),
                _RosterStatus(roster: roster),
              ],
            ],
          ),
        ),
        bottomNavigationBar: session.playMode == PlayMode.everyoneHasAPhone
            ? null
            : _ContinueBar(
                enabled: session.canEnterLobby,
                onContinue: () {
                  AppFeedbackScope.maybeRead(context)?.playButtonTap();
                  context.push(AppRoutes.lobby);
                },
              ),
      ),
    );
  }
}

class _CompanionModePanel extends StatelessWidget {
  const _CompanionModePanel({
    required this.onHostRoom,
    required this.onJoinRoom,
  });

  final VoidCallback onHostRoom;
  final VoidCallback onJoinRoom;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      key: const Key('companion-mode-panel'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'SAME-ROOM WI-FI PLAY',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.lime,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Connect everyone on their own phone',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'One player hosts a private room on Wi-Fi or a mobile hotspot. '
              'Everyone else joins with a 4-digit room code — secret roles and '
              'votes stay strictly private on each phone.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TactilePress(
              child: FilledButton.icon(
                key: const Key('host-room-cta'),
                onPressed: onHostRoom,
                icon: const Icon(Icons.wifi_tethering_rounded),
                label: const Text('HOST A PRIVATE ROOM'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TactilePress(
              child: OutlinedButton.icon(
                key: const Key('join-room-cta'),
                onPressed: onJoinRoom,
                icon: const Icon(Icons.login_rounded),
                label: const Text('JOIN A ROOM'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Theme.of(context).textTheme.headlineSmall);
  }
}

class _PlayersHeader extends StatelessWidget {
  const _PlayersHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = scheme.onSurfaceVariant;
    final ready = count >= PartyRules.minPlayers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: _SectionTitle("Who's playing?")),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 4,
                vertical: AppSpacing.xs + 1,
              ),
              decoration: BoxDecoration(
                color: ready
                    ? AppColors.lime.withValues(alpha: 0.16)
                    : scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: ready
                      ? AppColors.lime.withValues(alpha: 0.65)
                      : AppColors.outlineBright.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                '$count / ${PartyRules.maxPlayers}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: ready ? AppColors.lime : muted,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTextStyles.tabularFigures,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (var i = 0; i < PartyRules.maxPlayers; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: AnimatedContainer(
                  duration: AppMotion.effectiveDuration(
                    context,
                    AppMotion.fast,
                  ),
                  height: 6,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    color: i < count
                        ? (ready ? AppColors.lime : AppColors.coral)
                        : i < PartyRules.minPlayers
                        ? AppColors.outlineBright.withValues(alpha: 0.72)
                        : AppColors.outlineDark.withValues(alpha: 0.55),
                    boxShadow: i < count
                        ? [
                            BoxShadow(
                              color: (ready ? AppColors.lime : AppColors.coral)
                                  .withValues(alpha: 0.45),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        Text(
          'Nicknames only. Tap any player or avatar to personalise.',
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
      ],
    );
  }
}

class _RemovedFeedbackBanner extends StatelessWidget {
  const _RemovedFeedbackBanner({required this.nickname, required this.onUndo});

  final String nickname;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const Key('removed-player-banner'),
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.surfacePurpleHigh.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.coral.withValues(alpha: 0.55)),
        boxShadow: [
          AppShadows.neonGlow(
            AppColors.coral,
            alpha: 0.14,
            blur: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.person_remove_rounded,
            size: 15,
            color: AppColors.coral,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Removed $nickname',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.warmCream,
              ),
            ),
          ),
          if (onUndo != null)
            TextButton(
              key: const Key('undo-remove-button'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.lime,
                minimumSize: const Size(0, 30),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: onUndo,
              child: const Text('Undo'),
            ),
        ],
      ),
    );
  }
}

class _RosterStatus extends StatelessWidget {
  const _RosterStatus({required this.roster});

  final PlayerRoster roster;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ready = roster.isValid;
    final color = ready
        ? theme.colorScheme.tertiary
        : theme.colorScheme.onSurfaceVariant;
    return Row(
      children: [
        Icon(
          ready ? Icons.check_circle_rounded : Icons.info_outline_rounded,
          size: 20,
          color: color,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            rosterStatusMessage(roster),
            key: const Key('roster-status'),
            style: theme.textTheme.bodyMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _ContinueBar extends StatelessWidget {
  const _ContinueBar({required this.enabled, required this.onContinue});

  final bool enabled;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.78),
        border: Border(
          top: BorderSide(
            color: AppColors.outlineBright.withValues(alpha: 0.4),
          ),
        ),
      ),
      child: SafeArea(
        child: ContentWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm + 2,
              AppSpacing.screen,
              AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ArcadeButton(
                  label: 'Continue to lobby',
                  icon: Icons.arrow_forward_rounded,
                  tone: ArcadeTone.lime,
                  onPressed: enabled ? onContinue : null,
                ),
                if (!enabled) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Add at least ${PartyRules.minPlayers} players to continue.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
