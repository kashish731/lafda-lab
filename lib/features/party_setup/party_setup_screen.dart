import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_feedback_scope.dart';
import '../../app/party_session_controller.dart';
import '../../app/party_session_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/ambient_backdrop.dart';
import '../../core/widgets/content_width.dart';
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
      if (issue == null) _draftAvatarIndex = null;
    });
    if (issue != null) return;
    AppFeedbackScope.maybeRead(context)?.playSelect();
    _nicknameController.clear();
    if (controller.roster.isFull) _nicknameFocus.unfocus();
  }

  void _removePlayer(PartySessionController controller, String playerId) {
    controller.removePlayer(playerId);
    setState(() => _issue = null);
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
              Text(
                'Pick an avatar',
                style: Theme.of(sheetContext).textTheme.headlineSmall,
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
                NicknameInput(
                  controller: _nicknameController,
                  focusNode: _nicknameFocus,
                  enabled: !roster.isFull,
                  avatarIndex: draftAvatar,
                  onTapAvatar: () => _pickDraftAvatar(draftAvatar),
                  errorText: _issue == null
                      ? null
                      : nicknameIssueMessage(_issue!),
                  onSubmit: () => _addPlayer(controller),
                ),
                const SizedBox(height: AppSpacing.md),
                PlayerList(
                  players: roster.players,
                  hostPlayerId: session.hostPlayer?.id,
                  onEdit: (player) => _editPlayer(controller, player),
                  onRemove: (player) => _removePlayer(controller, player.id),
                ),
                const SizedBox(height: AppSpacing.sm),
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
                horizontal: AppSpacing.sm + 2,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: (ready ? AppColors.lime : scheme.surfaceContainerHigh)
                    .withValues(alpha: ready ? 0.16 : 1),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                '$count / ${PartyRules.maxPlayers}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: ready ? AppColors.lime : muted,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Nicknames only. Tap any avatar to personalise it.',
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
      ],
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
    return SafeArea(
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
                enabled: enabled,
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: enabled ? onContinue : null,
                    child: const Text('Continue to lobby'),
                  ),
                ),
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
    );
  }
}
