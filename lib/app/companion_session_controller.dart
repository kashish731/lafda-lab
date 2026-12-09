import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/companion/lan_companion_client.dart';
import '../data/companion/lan_companion_server.dart';
import '../data/companion/lan_room_discovery.dart';
import '../data/local/game_deck_repository.dart';
import '../domain/companion/companion_models.dart';
import '../domain/companion/companion_protocol.dart';
import '../domain/models/dare_category.dart';
import '../domain/models/game_definition.dart';
import '../domain/models/party_mood.dart';

enum CompanionConnectionStatus {
  idle,
  connecting,
  connected,
  reconnecting,
  closed,
  error,
}

/// App-level controller owning Companion-Phone ("Everyone Has a Phone") room
/// hosting, joining, reconnection, and local Wi-Fi room discovery.
///
/// Completely independent of offline Pass-the-Phone [PartySessionController].
class CompanionSessionController extends ChangeNotifier {
  CompanionSessionController({GameDeckRepository? deckRepository})
    : _deckRepository = deckRepository ?? GameDeckRepository.shared;

  final GameDeckRepository _deckRepository;

  LanCompanionServer? _server;
  LanCompanionClient? _client;
  StreamSubscription<CompanionClientEvent>? _clientSub;

  LanRoomDiscovery? _discovery;
  StreamSubscription<List<DiscoveredRoom>>? _discoverySub;
  List<DiscoveredRoom> _discoveredRooms = const [];

  CompanionConnectionStatus _status = CompanionConnectionStatus.idle;
  CompanionRoomSnapshot? _snapshot;
  String? _statusMessage;
  String? _transientError;

  // Saved connection coordinates for seamless reconnection on Wi-Fi hiccups.
  String? _lastHostAddress;
  int? _lastPort;
  String? _lastRoomCode;
  String? _lastNickname;
  int _lastAvatarIndex = 0;
  String? _clientToken;
  bool _manualDisconnect = false;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;

  CompanionConnectionStatus get status => _status;
  CompanionRoomSnapshot? get snapshot => _snapshot;
  String? get statusMessage => _statusMessage;
  String? get transientError => _transientError;
  List<DiscoveredRoom> get discoveredRooms => _discoveredRooms;
  bool get isHosting => _server != null && _server!.isRunning;
  bool get isInRoom =>
      _snapshot != null &&
      (_status == CompanionConnectionStatus.connected ||
          _status == CompanionConnectionStatus.reconnecting);

  void clearTransientError() {
    if (_transientError == null) return;
    _transientError = null;
    notifyListeners();
  }

  Future<void> startDiscovery() async {
    _discovery ??= LanRoomDiscovery();
    _discoverySub ??= _discovery!.roomsStream.listen((rooms) {
      _discoveredRooms = rooms;
      notifyListeners();
    });
    await _discovery!.start();
  }

  Future<void> stopDiscovery() async {
    await _discovery?.stop();
    _discoveredRooms = const [];
    notifyListeners();
  }

  /// Starts a local Wi-Fi room server on this phone and joins it as the Host.
  Future<bool> hostRoom({
    required String nickname,
    required int avatarIndex,
    InternetAddress? bindAddress,
    int preferredPort = CompanionProtocol.defaultPort,
    bool enableBeacon = true,
  }) async {
    await leaveOrCloseRoom(silent: true);
    _status = CompanionConnectionStatus.connecting;
    _statusMessage = 'Opening local Wi-Fi room...';
    _transientError = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _deckRepository.loadWhosThatPrompts(),
        _deckRepository.loadDarePrompts(),
        _deckRepository.loadImpostorPacks(),
      ]);

      final server = LanCompanionServer(
        whosThatPrompts: results[0] as dynamic,
        darePrompts: results[1] as dynamic,
        impostorPacks: results[2] as dynamic,
      );
      await server.start(
        preferredPort: preferredPort,
        bindAddress: bindAddress,
        enableBeacon: enableBeacon,
      );
      _server = server;

      return await _connectClient(
        hostAddress: '127.0.0.1',
        port: server.port,
        roomCode: server.roomCode,
        nickname: nickname,
        avatarIndex: avatarIndex,
      );
    } catch (_) {
      await _server?.close();
      _server = null;
      _status = CompanionConnectionStatus.error;
      _statusMessage =
          'Could not start a local room. Make sure Wi-Fi or Hotspot is on.';
      notifyListeners();
      return false;
    }
  }

  /// Joins an existing LAFDA LAB room hosted on the same Wi-Fi / hotspot.
  Future<bool> joinRoom({
    required String hostAddress,
    required int port,
    required String roomCode,
    required String nickname,
    required int avatarIndex,
  }) async {
    await leaveOrCloseRoom(silent: true);
    _status = CompanionConnectionStatus.connecting;
    _statusMessage = 'Joining room $roomCode...';
    _transientError = null;
    notifyListeners();

    return _connectClient(
      hostAddress: hostAddress,
      port: port,
      roomCode: roomCode,
      nickname: nickname,
      avatarIndex: avatarIndex,
    );
  }

  Future<bool> _connectClient({
    required String hostAddress,
    required int port,
    required String roomCode,
    required String nickname,
    required int avatarIndex,
    String? reconnectToken,
  }) async {
    _manualDisconnect = false;
    _lastHostAddress = hostAddress;
    _lastPort = port;
    _lastRoomCode = roomCode;
    _lastNickname = nickname;
    _lastAvatarIndex = avatarIndex;

    final client = LanCompanionClient();
    _client = client;
    final welcomeCompleter = Completer<bool>();

    _clientSub = client.events.listen((event) {
      switch (event) {
        case CompanionWelcomeEvent():
          _clientToken = event.clientToken;
          _snapshot = event.snapshot;
          _status = CompanionConnectionStatus.connected;
          _statusMessage = null;
          _transientError = null;
          _reconnectAttempts = 0;
          if (!welcomeCompleter.isCompleted) welcomeCompleter.complete(true);
          notifyListeners();
        case CompanionSnapshotEvent():
          _snapshot = event.snapshot;
          _status = CompanionConnectionStatus.connected;
          _statusMessage = null;
          notifyListeners();
        case CompanionErrorEvent():
          if (!welcomeCompleter.isCompleted) {
            _status = CompanionConnectionStatus.error;
            _statusMessage = event.message;
            welcomeCompleter.complete(false);
          } else {
            _transientError = event.message;
          }
          notifyListeners();
        case CompanionKickedEvent():
          _manualDisconnect = true;
          _snapshot = null;
          _status = CompanionConnectionStatus.closed;
          _statusMessage = event.reason;
          if (!welcomeCompleter.isCompleted) welcomeCompleter.complete(false);
          notifyListeners();
        case CompanionRoomClosedEvent():
          _manualDisconnect = true;
          _snapshot = null;
          _status = CompanionConnectionStatus.closed;
          _statusMessage = event.reason;
          if (!welcomeCompleter.isCompleted) welcomeCompleter.complete(false);
          notifyListeners();
        case CompanionDisconnectedEvent():
          if (!welcomeCompleter.isCompleted) {
            _status = CompanionConnectionStatus.error;
            _statusMessage = 'Could not reach the room host.';
            welcomeCompleter.complete(false);
            notifyListeners();
          } else if (!_manualDisconnect) {
            _scheduleReconnect();
          }
      }
    });

    try {
      await client.connect(
        hostAddress: hostAddress,
        port: port,
        roomCode: roomCode,
        nickname: nickname,
        avatarIndex: avatarIndex,
        clientToken: reconnectToken,
      );
      return await welcomeCompleter.future.timeout(
        const Duration(seconds: 6),
        onTimeout: () {
          _status = CompanionConnectionStatus.error;
          _statusMessage = 'Timed out waiting for the room host.';
          notifyListeners();
          return false;
        },
      );
    } catch (_) {
      _status = CompanionConnectionStatus.error;
      _statusMessage =
          'Could not connect to $hostAddress:$port. Check that both phones are on the same Wi-Fi.';
      notifyListeners();
      return false;
    }
  }

  void _scheduleReconnect() {
    if (_manualDisconnect ||
        _clientToken == null ||
        _lastHostAddress == null ||
        _lastPort == null ||
        _lastRoomCode == null ||
        _lastNickname == null) {
      _status = CompanionConnectionStatus.closed;
      _statusMessage = 'Disconnected from the room.';
      notifyListeners();
      return;
    }

    if (_reconnectAttempts >= 4) {
      _status = CompanionConnectionStatus.closed;
      _statusMessage = 'Lost connection to the room host.';
      notifyListeners();
      return;
    }

    _reconnectAttempts++;
    _status = CompanionConnectionStatus.reconnecting;
    _statusMessage = 'Reconnecting to room (attempt $_reconnectAttempts)...';
    notifyListeners();

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 2), () async {
      if (_manualDisconnect) return;
      await _clientSub?.cancel();
      _clientSub = null;
      await _client?.dispose();
      _client = null;
      await _connectClient(
        hostAddress: _lastHostAddress!,
        port: _lastPort!,
        roomCode: _lastRoomCode!,
        nickname: _lastNickname!,
        avatarIndex: _lastAvatarIndex,
        reconnectToken: _clientToken,
      );
    });
  }

  void updateConfig({
    GameId? gameId,
    PartyMood? mood,
    DareCategory? dareCategory,
  }) {
    _client?.send(CompanionProtocol.clientUpdateConfig, {
      if (gameId != null) 'gameId': gameId.name,
      if (mood != null) 'mood': mood.name,
      if (dareCategory != null) 'dareCategory': dareCategory.name,
    });
  }

  void kickPlayer(String playerId) {
    _client?.send(CompanionProtocol.clientKickPlayer, {'playerId': playerId});
  }

  void startGame() {
    _client?.send(CompanionProtocol.clientStartGame);
  }

  void returnToLobby() {
    _client?.send(CompanionProtocol.clientReturnToLobby);
  }

  void sendGameAction(
    String action, [
    Map<String, dynamic> payload = const {},
  ]) {
    _client?.sendGameAction(action, payload);
  }

  Future<void> leaveOrCloseRoom({bool silent = false}) async {
    _manualDisconnect = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    if (isHosting) {
      _client?.send(CompanionProtocol.clientCloseRoom);
    } else {
      _client?.send(CompanionProtocol.clientLeave);
    }

    await _clientSub?.cancel();
    _clientSub = null;
    await _client?.dispose();
    _client = null;

    await _server?.close();
    _server = null;

    _snapshot = null;
    _clientToken = null;
    _transientError = null;
    _status = CompanionConnectionStatus.idle;
    _statusMessage = null;
    if (!silent) notifyListeners();
  }

  @override
  void dispose() {
    _manualDisconnect = true;
    _reconnectTimer?.cancel();
    _discoverySub?.cancel();
    _discovery?.dispose();
    _clientSub?.cancel();
    _client?.dispose();
    _server?.close();
    super.dispose();
  }
}
