import 'dart:async';
import 'dart:io';

import '../../domain/companion/companion_models.dart';
import '../../domain/companion/companion_protocol.dart';

sealed class CompanionClientEvent {
  const CompanionClientEvent();
}

class CompanionWelcomeEvent extends CompanionClientEvent {
  const CompanionWelcomeEvent({
    required this.playerId,
    required this.clientToken,
    required this.snapshot,
  });

  final String playerId;
  final String clientToken;
  final CompanionRoomSnapshot snapshot;
}

class CompanionSnapshotEvent extends CompanionClientEvent {
  const CompanionSnapshotEvent(this.snapshot);

  final CompanionRoomSnapshot snapshot;
}

class CompanionErrorEvent extends CompanionClientEvent {
  const CompanionErrorEvent({required this.code, required this.message});

  final String code;
  final String message;
}

class CompanionKickedEvent extends CompanionClientEvent {
  const CompanionKickedEvent(this.reason);

  final String reason;
}

class CompanionRoomClosedEvent extends CompanionClientEvent {
  const CompanionRoomClosedEvent(this.reason);

  final String reason;
}

class CompanionDisconnectedEvent extends CompanionClientEvent {
  const CompanionDisconnectedEvent();
}

/// WebSocket client connecting a player's phone to a [LanCompanionServer].
class LanCompanionClient {
  LanCompanionClient();

  WebSocket? _socket;
  final StreamController<CompanionClientEvent> _events =
      StreamController<CompanionClientEvent>.broadcast();
  bool _disposed = false;

  Stream<CompanionClientEvent> get events => _events.stream;
  bool get isConnected =>
      _socket != null && _socket!.readyState == WebSocket.open;

  Future<void> connect({
    required String hostAddress,
    required int port,
    required String roomCode,
    required String nickname,
    required int avatarIndex,
    String? clientToken,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    await disconnect();
    final uri = Uri(
      scheme: 'ws',
      host: hostAddress.trim(),
      port: port,
      path: '/ws',
    );
    final socket = await WebSocket.connect(uri.toString()).timeout(timeout);
    _socket = socket;

    socket.listen(
      (raw) {
        final msg = CompanionProtocol.tryDecode(raw);
        if (msg == null || _disposed) return;
        final type = msg['type'] as String;
        switch (type) {
          case CompanionProtocol.serverWelcome:
            _events.add(
              CompanionWelcomeEvent(
                playerId: msg['playerId'] as String,
                clientToken: msg['clientToken'] as String,
                snapshot: CompanionRoomSnapshot.fromJson(
                  msg['snapshot'] as Map<String, dynamic>,
                ),
              ),
            );
          case CompanionProtocol.serverState:
            _events.add(
              CompanionSnapshotEvent(
                CompanionRoomSnapshot.fromJson(
                  msg['snapshot'] as Map<String, dynamic>,
                ),
              ),
            );
          case CompanionProtocol.serverError:
            _events.add(
              CompanionErrorEvent(
                code: msg['code'] as String? ?? 'error',
                message: msg['message'] as String? ?? 'Something went wrong.',
              ),
            );
          case CompanionProtocol.serverKicked:
            _events.add(
              CompanionKickedEvent(
                msg['reason'] as String? ?? 'Removed by host.',
              ),
            );
          case CompanionProtocol.serverRoomClosed:
            _events.add(
              CompanionRoomClosedEvent(
                msg['reason'] as String? ?? 'Room closed.',
              ),
            );
          case CompanionProtocol.serverPong:
            break;
        }
      },
      onDone: () {
        if (!_disposed && identical(_socket, socket)) {
          _socket = null;
          _events.add(const CompanionDisconnectedEvent());
        }
      },
      onError: (_) {
        if (!_disposed && identical(_socket, socket)) {
          _socket = null;
          _events.add(const CompanionDisconnectedEvent());
        }
      },
      cancelOnError: true,
    );

    send(CompanionProtocol.clientJoin, {
      'roomCode': roomCode.trim().toUpperCase(),
      'nickname': nickname,
      'avatarIndex': avatarIndex,
      'clientToken': ?clientToken,
    });
  }

  void send(String type, [Map<String, dynamic> data = const {}]) {
    final ws = _socket;
    if (ws == null) return;
    try {
      ws.add(CompanionProtocol.encode(type, data));
    } catch (_) {}
  }

  void sendGameAction(
    String action, [
    Map<String, dynamic> payload = const {},
  ]) {
    send(CompanionProtocol.clientGameAction, {
      'action': action,
      'payload': payload,
    });
  }

  Future<void> disconnect() async {
    final ws = _socket;
    _socket = null;
    if (ws != null) {
      try {
        await ws.close();
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await disconnect();
    await _events.close();
  }
}
