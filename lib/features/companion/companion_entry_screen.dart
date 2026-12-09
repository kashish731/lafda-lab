import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_feedback_scope.dart';
import '../../app/companion_session_controller.dart';
import '../../app/companion_session_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/ambient_backdrop.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/player_avatar.dart';
import '../../core/widgets/tactile_press.dart';
import '../../domain/companion/companion_models.dart';
import '../../domain/companion/companion_protocol.dart';
import '../../domain/models/party_rules.dart';
import '../../domain/models/player_roster.dart';
import '../party_setup/widgets/player_edit_sheet.dart';

enum CompanionEntryMode { host, join }

/// Entry screen for hosting or joining a local Wi-Fi Companion-Phone room.
class CompanionEntryScreen extends StatefulWidget {
  const CompanionEntryScreen({super.key, required this.mode});

  final CompanionEntryMode mode;

  @override
  State<CompanionEntryScreen> createState() => _CompanionEntryScreenState();
}

class _CompanionEntryScreenState extends State<CompanionEntryScreen> {
  final _nicknameController = TextEditingController();
  final _roomCodeController = TextEditingController();
  final _hostAddressController = TextEditingController();
  final _portController = TextEditingController(
    text: '${CompanionProtocol.defaultPort}',
  );

  int _avatarIndex = 0;
  String? _validationError;
  bool _busy = false;
  CompanionSessionController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller == null && widget.mode == CompanionEntryMode.join) {
      _controller = CompanionSessionScope.read(context);
      _controller!.startDiscovery();
    }
  }

  @override
  void dispose() {
    if (widget.mode == CompanionEntryMode.join) {
      _controller?.stopDiscovery();
    }
    _nicknameController.dispose();
    _roomCodeController.dispose();
    _hostAddressController.dispose();
    _portController.dispose();
    super.dispose();
  }

  String? _validateNickname() {
    final normalized = PlayerRoster.normalise(_nicknameController.text);
    if (normalized.isEmpty) return 'Type your nickname first.';
    if (normalized.length > PartyRules.maxNicknameLength) {
      return 'Keep it short: ${PartyRules.maxNicknameLength} characters max.';
    }
    return null;
  }

  Future<void> _hostRoom() async {
    final err = _validateNickname();
    if (err != null) {
      setState(() => _validationError = err);
      return;
    }
    setState(() {
      _validationError = null;
      _busy = true;
    });
    AppFeedbackScope.maybeRead(context)?.playButtonTap();
    final controller = CompanionSessionScope.read(context);
    final ok = await controller.hostRoom(
      nickname: PlayerRoster.normalise(_nicknameController.text),
      avatarIndex: _avatarIndex,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      context.go(AppRoutes.companionLobby);
    }
  }

  Future<void> _joinRoom({
    String? hostAddress,
    int? port,
    String? roomCode,
  }) async {
    final err = _validateNickname();
    if (err != null) {
      setState(() => _validationError = err);
      return;
    }
    final resolvedCode = (roomCode ?? _roomCodeController.text).trim();
    final resolvedHost = (hostAddress ?? _hostAddressController.text).trim();
    final resolvedPort =
        port ??
        int.tryParse(_portController.text.trim()) ??
        CompanionProtocol.defaultPort;

    if (resolvedCode.length < 4) {
      setState(() => _validationError = 'Enter the 4-digit room code.');
      return;
    }
    if (resolvedHost.isEmpty) {
      setState(
        () => _validationError = 'Tap a nearby room above or enter the host IP shown on their screen.',
      );
      return;
    }

    setState(() {
      _validationError = null;
      _busy = true;
    });
    AppFeedbackScope.maybeRead(context)?.playButtonTap();
    final controller = CompanionSessionScope.read(context);
    final ok = await controller.joinRoom(
      hostAddress: resolvedHost,
      port: resolvedPort,
      roomCode: resolvedCode,
      nickname: PlayerRoster.normalise(_nicknameController.text),
      avatarIndex: _avatarIndex,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      context.go(AppRoutes.companionLobby);
    }
  }

  void _pickAvatar() {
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
                'Pick your avatar',
                style: Theme.of(sheetContext).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.md),
              AvatarPickerGrid(
                selectedIndex: _avatarIndex,
                nicknamePreview: _nicknameController.text,
                onSelect: (index) {
                  setState(() => _avatarIndex = index);
                  Navigator.of(sheetContext).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final companion = CompanionSessionScope.of(context);
    final isHost = widget.mode == CompanionEntryMode.host;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final errorBanner =
        _validationError ??
        (companion.status == CompanionConnectionStatus.error
            ? companion.statusMessage
            : null);

    return AmbientBackdrop(
      accentColor: isHost ? AppColors.electricPurple : AppColors.lime,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(isHost ? 'Host a room' : 'Join a room')),
        body: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.xl,
            ),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'YOUR PROFILE',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.lime,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            onTap: _pickAvatar,
                            child: PlayerAvatar(
                              nickname: _nicknameController.text.isEmpty
                                  ? '?'
                                  : _nicknameController.text,
                              avatarIndex: _avatarIndex,
                              size: 52,
                              highlighted: true,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: TextField(
                              key: const Key('companion-nickname-field'),
                              controller: _nicknameController,
                              maxLength: PartyRules.maxNicknameLength,
                              textCapitalization: TextCapitalization.words,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Your nickname',
                                hintText: 'e.g. Riya',
                                counterText: '',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Tap your avatar to customize it. Nicknames stay local to this room.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (!isHost) ...[
                const SizedBox(height: AppSpacing.md),
                _NearbyRoomsSection(
                  rooms: companion.discoveredRooms,
                  busy: _busy,
                  onTapRoom: (room) => _joinRoom(
                    hostAddress: room.hostAddress,
                    port: room.port,
                    roomCode: room.roomCode,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OR JOIN WITH ROOM CODE',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextField(
                          key: const Key('companion-room-code-field'),
                          controller: _roomCodeController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: const InputDecoration(
                            labelText: '4-digit room code',
                            hintText: 'e.g. 4829',
                            counterText: '',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                key: const Key('companion-host-ip-field'),
                                controller: _hostAddressController,
                                keyboardType: TextInputType.url,
                                decoration: const InputDecoration(
                                  labelText: 'Host IP',
                                  hintText: '192.168.1.42',
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                key: const Key('companion-port-field'),
                                controller: _portController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Port',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              if (errorBanner != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.coral.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppRadius.button),
                    border: Border.all(
                      color: AppColors.coral.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Text(
                    errorBanner,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.warmCream,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.lg),
              TactilePress(
                enabled: !_busy,
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: Key(
                      isHost ? 'create-room-submit' : 'join-room-submit',
                    ),
                    onPressed: _busy
                        ? null
                        : (isHost ? _hostRoom : () => _joinRoom()),
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            isHost
                                ? Icons.wifi_tethering_rounded
                                : Icons.login_rounded,
                          ),
                    label: Text(
                      _busy
                          ? (isHost ? 'Opening room...' : 'Connecting...')
                          : (isHost ? 'CREATE ROOM' : 'JOIN ROOM'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NearbyRoomsSection extends StatelessWidget {
  const _NearbyRoomsSection({
    required this.rooms,
    required this.busy,
    required this.onTapRoom,
  });

  final List<DiscoveredRoom> rooms;
  final bool busy;
  final ValueChanged<DiscoveredRoom> onTapRoom;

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
                const Icon(
                  Icons.radar_rounded,
                  size: 16,
                  color: AppColors.lime,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Text(
                  'NEARBY ROOMS ON THIS WI-FI',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.lime,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (rooms.isEmpty)
              Text(
                'Scanning your Wi-Fi for open LAFDA LAB rooms... '
                'If your hotspot blocks auto-discovery, enter the code and IP below.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else
              for (final room in rooms)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.surfacePurpleHigh,
                    child: Icon(Icons.groups_rounded, color: AppColors.lime),
                  ),
                  title: Text("${room.hostName}'s Room"),
                  subtitle: Text(
                    'Code ${room.roomCode} · ${room.playerCount}/8 players'
                    '${room.inProgress ? ' · In game' : ''}',
                  ),
                  trailing: FilledButton(
                    onPressed: (busy || room.inProgress)
                        ? null
                        : () => onTapRoom(room),
                    child: const Text('Join'),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
