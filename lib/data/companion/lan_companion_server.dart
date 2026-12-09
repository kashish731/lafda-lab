import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../domain/companion/companion_game_coordinator.dart';
import '../../domain/companion/companion_models.dart';
import '../../domain/companion/companion_protocol.dart';
import '../../domain/models/dare_category.dart';
import '../../domain/models/game_definition.dart';
import '../../domain/models/party_mood.dart';
import '../../domain/models/party_rules.dart';
import '../../domain/models/player.dart';
import '../../domain/models/player_roster.dart';
import '../../domain/models/prompts.dart';

class _SeatedMember {
  _SeatedMember({required this.member, required this.clientToken, this.socket});

  RoomMember member;
  final String clientToken;
  WebSocket? socket;
}

/// Host-authoritative local Wi-Fi / LAN WebSocket server for Companion-Phone
/// play ("Everyone Has a Phone").
///
/// Runs directly on the host device using `dart:io` — zero cloud backend or
/// external dependencies required. Every connected socket receives ONLY its own
/// privacy-projected [CompanionRoomSnapshot].
class LanCompanionServer {
  LanCompanionServer({
    required List<WhosThatPrompt> whosThatPrompts,
    required List<DarePrompt> darePrompts,
    required List<ImpostorPack> impostorPacks,
    this.whosThatTotalRounds = 5,
    this.idleExpiry = CompanionProtocol.roomIdleExpiry,
    Random? random,
  }) : _whosThatPrompts = List.unmodifiable(whosThatPrompts),
       _darePrompts = List.unmodifiable(darePrompts),
       _impostorPacks = List.unmodifiable(impostorPacks),
       _random = random ?? Random();

  final List<WhosThatPrompt> _whosThatPrompts;
  final List<DarePrompt> _darePrompts;
  final List<ImpostorPack> _impostorPacks;
  final int whosThatTotalRounds;
  final Duration idleExpiry;
  final Random _random;

  HttpServer? _httpServer;
  RawDatagramSocket? _beaconSocket;
  Timer? _beaconTimer;
  Timer? _expiryTimer;

  String _roomCode = '';
  String _advertisedHostAddress = '127.0.0.1';
  int _port = 0;
  DateTime _expiresAt = DateTime.now();
  CompanionRoomPhase _phase = CompanionRoomPhase.lobby;
  GameId _selectedGameId = GameId.whosThat;
  PartyMood _mood = PartyMood.chill;
  DareCategory _dareCategory = DareCategory.funny;

  int _nextPlayerSeq = 1;
  final List<_SeatedMember> _members = [];
  CompanionGameSession? _activeGame;
  bool _closed = false;

  String get roomCode => _roomCode;
  String get hostAddress => _advertisedHostAddress;
  int get port => _port;
  bool get isRunning => _httpServer != null && !_closed;

  Future<void> start({
    int preferredPort = CompanionProtocol.defaultPort,
    InternetAddress? bindAddress,
    bool enableBeacon = true,
    String? fixedRoomCode,
  }) async {
    _closed = false;
    _roomCode = fixedRoomCode ?? _generateRoomCode();
    final address = bindAddress ?? InternetAddress.anyIPv4;

    try {
      _httpServer = await HttpServer.bind(address, preferredPort);
    } on SocketException {
      _httpServer = await HttpServer.bind(address, 0);
    }
    _port = _httpServer!.port;
    _advertisedHostAddress = bindAddress != null && !bindAddress.isLoopback
        ? bindAddress.address
        : (bindAddress?.isLoopback == true
              ? '127.0.0.1'
              : await _detectLanIpv4());

    _touchExpiry();
    _httpServer!.listen(_handleHttpRequest);

    if (enableBeacon) {
      await _startBeacon();
    }
  }

  Future<void> close({String reason = 'The host ended the room.'}) async {
    if (_closed) return;
    _closed = true;
    _phase = CompanionRoomPhase.closed;
    _beaconTimer?.cancel();
    _beaconTimer = null;
    _beaconSocket?.close();
    _beaconSocket = null;
    _expiryTimer?.cancel();
    _expiryTimer = null;

    final payload = CompanionProtocol.encode(
      CompanionProtocol.serverRoomClosed,
      {'reason': reason},
    );
    for (final seated in List<_SeatedMember>.from(_members)) {
      final ws = seated.socket;
      seated.socket = null;
      if (ws != null) {
        try {
          ws.add(payload);
          await ws.close(WebSocketStatus.normalClosure, reason);
        } catch (_) {}
      }
    }
    await _httpServer?.close(force: true);
    _httpServer = null;
  }

  void _touchExpiry() {
    _expiresAt = DateTime.now().add(idleExpiry);
    _expiryTimer?.cancel();
    _expiryTimer = Timer(idleExpiry, () {
      close(reason: 'Room expired after inactivity.');
    });
  }

  Future<void> _startBeacon() async {
    try {
      _beaconSocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0)
        ..broadcastEnabled = true;
      _beaconTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        _sendBeacon();
      });
      _sendBeacon();
    } catch (_) {
      // Broadcast may be unavailable in restricted networks/emulators; manual
      // IP + room code join still works cleanly.
    }
  }

  void _sendBeacon() {
    final socket = _beaconSocket;
    if (socket == null || _closed || _members.isEmpty) return;
    final host = _members.firstWhere(
      (m) => m.member.isHost,
      orElse: () => _members.first,
    );
    final room = DiscoveredRoom(
      roomCode: _roomCode,
      hostName: host.member.player.nickname,
      hostAddress: _advertisedHostAddress,
      port: _port,
      playerCount: _members.length,
      inProgress: _phase == CompanionRoomPhase.playing,
      seenAt: DateTime.now(),
    );
    final bytes = utf8.encode(jsonEncode(room.toBeaconJson()));
    try {
      socket.send(
        bytes,
        InternetAddress('255.255.255.255'),
        CompanionProtocol.discoveryPort,
      );
    } catch (_) {}
  }

  Future<void> _handleHttpRequest(HttpRequest request) async {
    if (request.uri.path == '/ws' &&
        WebSocketTransformer.isUpgradeRequest(request)) {
      final ws = await WebSocketTransformer.upgrade(request);
      _attachSocket(ws);
      return;
    }

    // Simple local health/info response (contains no secrets).
    request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType.json
      ..write(
        jsonEncode({
          'app': 'LAFDA LAB',
          'roomActive': !_closed,
          'players': _members.length,
        }),
      );
    await request.response.close();
  }

  void _attachSocket(WebSocket socket) {
    _SeatedMember? boundMember;

    socket.listen(
      (raw) {
        if (_closed) return;
        final msg = CompanionProtocol.tryDecode(raw);
        if (msg == null) {
          _sendError(socket, 'bad_payload', 'Unreadable message.');
          return;
        }
        _touchExpiry();
        final type = msg['type'] as String;

        if (type == CompanionProtocol.clientPing) {
          _safeSend(
            socket,
            CompanionProtocol.encode(CompanionProtocol.serverPong),
          );
          return;
        }

        if (type == CompanionProtocol.clientJoin) {
          boundMember = _handleJoin(socket, msg);
          return;
        }

        final actor = boundMember;
        if (actor == null) {
          _sendError(socket, 'not_joined', 'Join the room first.');
          return;
        }

        _handleAuthenticatedMessage(actor, socket, type, msg);
      },
      onDone: () {
        if (_closed) return;
        final actor = boundMember;
        if (actor != null && identical(actor.socket, socket)) {
          actor.socket = null;
          actor.member = actor.member.copyWith(isConnected: false);
          _broadcastSnapshots();
        }
      },
      onError: (_) {
        if (_closed) return;
        final actor = boundMember;
        if (actor != null && identical(actor.socket, socket)) {
          actor.socket = null;
          actor.member = actor.member.copyWith(isConnected: false);
          _broadcastSnapshots();
        }
      },
      cancelOnError: true,
    );
  }

  _SeatedMember? _handleJoin(WebSocket socket, Map<String, dynamic> msg) {
    final code = (msg['roomCode'] as String? ?? '').trim().toUpperCase();
    if (code != _roomCode) {
      _sendError(socket, 'invalid_room_code', 'Room code does not match.');
      return null;
    }

    // Reconnection path using existing clientToken.
    final providedToken = msg['clientToken'];
    if (providedToken is String && providedToken.isNotEmpty) {
      for (final seated in _members) {
        if (seated.clientToken == providedToken) {
          seated.socket?.close();
          seated.socket = socket;
          seated.member = seated.member.copyWith(isConnected: true);
          _safeSend(
            socket,
            CompanionProtocol.encode(CompanionProtocol.serverWelcome, {
              'playerId': seated.member.player.id,
              'clientToken': seated.clientToken,
              'snapshot': _snapshotFor(seated.member.player.id).toJson(),
            }),
          );
          _broadcastSnapshots();
          return seated;
        }
      }
    }

    if (_phase == CompanionRoomPhase.playing) {
      _sendError(
        socket,
        'game_in_progress',
        'A game is already underway in this room. Ask the host to return to the lobby.',
      );
      return null;
    }

    if (_members.length >= PartyRules.maxPlayers) {
      _sendError(
        socket,
        'room_full',
        'This room is full (${PartyRules.maxPlayers} players max).',
      );
      return null;
    }

    final rawNickname = msg['nickname'] as String? ?? '';
    final normalized = PlayerRoster.normalise(rawNickname);
    if (normalized.isEmpty) {
      _sendError(socket, 'empty_nickname', 'Type a nickname before joining.');
      return null;
    }
    if (normalized.length > PartyRules.maxNicknameLength) {
      _sendError(
        socket,
        'nickname_too_long',
        'Nicknames must be ${PartyRules.maxNicknameLength} characters or fewer.',
      );
      return null;
    }
    final duplicate = _members.any(
      (m) => m.member.player.nickname.toLowerCase() == normalized.toLowerCase(),
    );
    if (duplicate) {
      _sendError(
        socket,
        'duplicate_nickname',
        'Someone in the room already uses "$normalized".',
      );
      return null;
    }

    final avatarRaw = msg['avatarIndex'];
    final avatarIndex = avatarRaw is num
        ? avatarRaw.toInt().clamp(0, 7)
        : (_members.length % 8);
    final playerId = 'p-${_nextPlayerSeq++}';
    final isHost = _members.isEmpty;
    final token = _generateToken();
    final seated = _SeatedMember(
      member: RoomMember(
        player: Player(
          id: playerId,
          nickname: normalized,
          avatarIndex: avatarIndex,
        ),
        isHost: isHost,
        isConnected: true,
      ),
      clientToken: token,
      socket: socket,
    );
    _members.add(seated);

    _safeSend(
      socket,
      CompanionProtocol.encode(CompanionProtocol.serverWelcome, {
        'playerId': playerId,
        'clientToken': token,
        'snapshot': _snapshotFor(playerId).toJson(),
      }),
    );
    _broadcastSnapshots();
    _sendBeacon();
    return seated;
  }

  void _handleAuthenticatedMessage(
    _SeatedMember actor,
    WebSocket socket,
    String type,
    Map<String, dynamic> msg,
  ) {
    final isHost = actor.member.isHost;

    switch (type) {
      case CompanionProtocol.clientLeave:
        _removeMember(actor.member.player.id, notifyKick: false);
      case CompanionProtocol.clientCloseRoom:
        if (!isHost) {
          _sendError(socket, 'host_only', 'Only the host can close the room.');
          return;
        }
        close(reason: '${actor.member.player.nickname} closed the room.');
      case CompanionProtocol.clientKickPlayer:
        if (!isHost) {
          _sendError(socket, 'host_only', 'Only the host can remove players.');
          return;
        }
        final targetId = msg['playerId'];
        if (targetId is! String || targetId == actor.member.player.id) {
          _sendError(socket, 'invalid_target', 'Cannot kick that player.');
          return;
        }
        _removeMember(targetId, notifyKick: true);
      case CompanionProtocol.clientUpdateConfig:
        if (!isHost) {
          _sendError(socket, 'host_only', 'Only the host can change settings.');
          return;
        }
        if (_phase != CompanionRoomPhase.lobby) {
          _sendError(
            socket,
            'game_in_progress',
            'Return to the lobby before changing games.',
          );
          return;
        }
        final gameIdRaw = msg['gameId'];
        if (gameIdRaw is String &&
            GameId.values.any((g) => g.name == gameIdRaw)) {
          _selectedGameId = GameId.values.byName(gameIdRaw);
        }
        final moodRaw = msg['mood'];
        if (moodRaw is String &&
            PartyMood.values.any((m) => m.name == moodRaw)) {
          _mood = PartyMood.values.byName(moodRaw);
        }
        final dareCatRaw = msg['dareCategory'];
        if (dareCatRaw is String &&
            DareCategory.values.any((c) => c.name == dareCatRaw)) {
          _dareCategory = DareCategory.values.byName(dareCatRaw);
        }
        _broadcastSnapshots();
      case CompanionProtocol.clientStartGame:
        if (!isHost) {
          _sendError(socket, 'host_only', 'Only the host can start the game.');
          return;
        }
        try {
          _activeGame = CompanionGameCoordinator.create(
            gameId: _selectedGameId,
            players: _members.map((m) => m.member.player).toList(),
            mood: _mood,
            dareCategory: _dareCategory,
            whosThatPrompts: _whosThatPrompts,
            darePrompts: _darePrompts,
            impostorPacks: _impostorPacks,
            whosThatTotalRounds: whosThatTotalRounds,
            random: _random,
          );
          _phase = CompanionRoomPhase.playing;
          _broadcastSnapshots();
          _sendBeacon();
        } on CompanionActionError catch (err) {
          _sendError(socket, err.code, err.message);
        }
      case CompanionProtocol.clientReturnToLobby:
        if (!isHost) {
          _sendError(
            socket,
            'host_only',
            'Only the host can return the room to the lobby.',
          );
          return;
        }
        _activeGame = null;
        _phase = CompanionRoomPhase.lobby;
        _broadcastSnapshots();
        _sendBeacon();
      case CompanionProtocol.clientGameAction:
        final game = _activeGame;
        if (_phase != CompanionRoomPhase.playing || game == null) {
          _sendError(socket, 'no_active_game', 'No game is currently running.');
          return;
        }
        final action = msg['action'];
        final payload = msg['payload'];
        if (action is! String) {
          _sendError(socket, 'bad_action', 'Missing game action.');
          return;
        }
        try {
          game.handleAction(
            actorPlayerId: actor.member.player.id,
            actorIsHost: isHost,
            action: action,
            payload: payload is Map<String, dynamic> ? payload : const {},
          );
          _broadcastSnapshots();
        } on CompanionActionError catch (err) {
          _sendError(socket, err.code, err.message);
        }
      default:
        _sendError(socket, 'unknown_type', 'Unsupported message type.');
    }
  }

  void _removeMember(String playerId, {required bool notifyKick}) {
    final index = _members.indexWhere((m) => m.member.player.id == playerId);
    if (index == -1) return;
    final removed = _members.removeAt(index);

    if (notifyKick && removed.socket != null) {
      _safeSend(
        removed.socket!,
        CompanionProtocol.encode(CompanionProtocol.serverKicked, {
          'reason': 'You were removed from the room by the host.',
        }),
      );
      removed.socket!.close();
    } else {
      removed.socket?.close();
    }

    if (_members.isEmpty) {
      close(reason: 'All players left the room.');
      return;
    }

    // Transfer host if the host left.
    if (removed.member.isHost && !_members.any((m) => m.member.isHost)) {
      _members.first.member = _members.first.member.copyWith(isHost: true);
    }

    // If a player leaves mid-game and fewer than minPlayers remain, safely
    // return the room to the lobby.
    if (_phase == CompanionRoomPhase.playing &&
        _members.length < PartyRules.minPlayers) {
      _activeGame = null;
      _phase = CompanionRoomPhase.lobby;
    }

    _broadcastSnapshots();
    _sendBeacon();
  }

  CompanionRoomSnapshot _snapshotFor(String viewerPlayerId) {
    return CompanionRoomSnapshot(
      roomCode: _roomCode,
      hostAddress: _advertisedHostAddress,
      port: _port,
      phase: _phase,
      selectedGameId: _selectedGameId,
      mood: _mood,
      dareCategory: _dareCategory,
      members: [for (final s in _members) s.member],
      viewerPlayerId: viewerPlayerId,
      expiresAtMillis: _expiresAt.millisecondsSinceEpoch,
      gameState: _activeGame?.projectForPlayer(viewerPlayerId),
    );
  }

  void _broadcastSnapshots() {
    for (final seated in _members) {
      final ws = seated.socket;
      if (ws == null) continue;
      final snapshot = _snapshotFor(seated.member.player.id);
      _safeSend(
        ws,
        CompanionProtocol.encode(CompanionProtocol.serverState, {
          'snapshot': snapshot.toJson(),
        }),
      );
    }
  }

  void _sendError(WebSocket socket, String code, String message) {
    _safeSend(
      socket,
      CompanionProtocol.encode(CompanionProtocol.serverError, {
        'code': code,
        'message': message,
      }),
    );
  }

  void _safeSend(WebSocket socket, String data) {
    try {
      socket.add(data);
    } catch (_) {}
  }

  String _generateRoomCode() {
    final code = 1000 + _random.nextInt(9000);
    return '$code';
  }

  String _generateToken() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(
      24,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
  }

  Future<String> _detectLanIpv4() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
        includeLinkLocal: false,
      );
      String? fallback;
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (ip.startsWith('192.168.') || ip.startsWith('10.')) {
            return ip;
          }
          fallback ??= ip;
        }
      }
      return fallback ?? '127.0.0.1';
    } catch (_) {
      return '127.0.0.1';
    }
  }
}
