import 'dart:convert';

/// Wire protocol constants and JSON codecs for LAFDA LAB Companion-Phone sync.
///
/// Transport-agnostic: usable over local Wi-Fi WebSockets today and adaptable
/// to cloud backends (e.g. Firebase Realtime DB) later without touching UI.
abstract final class CompanionProtocol {
  static const int defaultPort = 4242;
  static const int discoveryPort = 4243;
  static const Duration roomIdleExpiry = Duration(hours: 2);

  // Client -> Server message types.
  static const String clientJoin = 'join';
  static const String clientLeave = 'leave';
  static const String clientUpdateConfig = 'update_config';
  static const String clientKickPlayer = 'kick_player';
  static const String clientStartGame = 'start_game';
  static const String clientReturnToLobby = 'return_to_lobby';
  static const String clientCloseRoom = 'close_room';
  static const String clientGameAction = 'game_action';
  static const String clientPing = 'ping';

  // Server -> Client message types.
  static const String serverWelcome = 'welcome';
  static const String serverState = 'state';
  static const String serverError = 'error';
  static const String serverKicked = 'kicked';
  static const String serverRoomClosed = 'room_closed';
  static const String serverPong = 'pong';

  static String encode(String type, [Map<String, dynamic> data = const {}]) =>
      jsonEncode({'type': type, ...data});

  static Map<String, dynamic>? tryDecode(dynamic raw) {
    if (raw is! String) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic> && decoded['type'] is String) {
        return decoded;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
