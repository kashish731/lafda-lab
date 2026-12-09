import '../models/dare_category.dart';
import '../models/game_definition.dart';
import '../models/party_mood.dart';
import '../models/party_rules.dart';
import '../models/player.dart';

/// Lifecycle state of a Companion-Phone room.
enum CompanionRoomPhase { lobby, playing, closed }

/// A joined participant inside a companion room (safe for broadcast — never
/// contains private reconnection tokens, roles, or votes).
class RoomMember {
  const RoomMember({
    required this.player,
    required this.isHost,
    required this.isConnected,
  });

  final Player player;
  final bool isHost;
  final bool isConnected;

  RoomMember copyWith({Player? player, bool? isHost, bool? isConnected}) =>
      RoomMember(
        player: player ?? this.player,
        isHost: isHost ?? this.isHost,
        isConnected: isConnected ?? this.isConnected,
      );

  Map<String, dynamic> toJson() => {
    'id': player.id,
    'nickname': player.nickname,
    'avatarIndex': player.avatarIndex,
    'isHost': isHost,
    'isConnected': isConnected,
  };

  factory RoomMember.fromJson(Map<String, dynamic> json) => RoomMember(
    player: Player(
      id: json['id'] as String,
      nickname: json['nickname'] as String,
      avatarIndex: (json['avatarIndex'] as num).toInt(),
    ),
    isHost: json['isHost'] as bool,
    isConnected: json['isConnected'] as bool,
  );
}

/// Metadata advertised over local Wi-Fi UDP broadcast for zero-typing room join.
class DiscoveredRoom {
  const DiscoveredRoom({
    required this.roomCode,
    required this.hostName,
    required this.hostAddress,
    required this.port,
    required this.playerCount,
    required this.inProgress,
    required this.seenAt,
  });

  final String roomCode;
  final String hostName;
  final String hostAddress;
  final int port;
  final int playerCount;
  final bool inProgress;
  final DateTime seenAt;

  String get endpointKey => '$hostAddress:$port/$roomCode';

  Map<String, dynamic> toBeaconJson() => {
    'app': 'lafda_lab',
    'v': 1,
    'roomCode': roomCode,
    'hostName': hostName,
    'hostAddress': hostAddress,
    'port': port,
    'playerCount': playerCount,
    'inProgress': inProgress,
  };

  static DiscoveredRoom? tryFromBeaconJson(
    Map<String, dynamic> json,
    String fallbackAddress,
    DateTime seenAt,
  ) {
    if (json['app'] != 'lafda_lab') return null;
    final roomCode = json['roomCode'];
    final hostName = json['hostName'];
    final port = json['port'];
    final playerCount = json['playerCount'];
    if (roomCode is! String ||
        hostName is! String ||
        port is! num ||
        playerCount is! num) {
      return null;
    }
    final advertisedAddress = json['hostAddress'];
    return DiscoveredRoom(
      roomCode: roomCode,
      hostName: hostName,
      hostAddress: (advertisedAddress is String && advertisedAddress.isNotEmpty)
          ? advertisedAddress
          : fallbackAddress,
      port: port.toInt(),
      playerCount: playerCount.toInt(),
      inProgress: json['inProgress'] == true,
      seenAt: seenAt,
    );
  }
}

/// Per-client projected snapshot of the entire companion room.
///
/// Built specifically for [viewerPlayerId]: any private role, secret word, or
/// secret ballot belonging to other players is omitted before serialization.
class CompanionRoomSnapshot {
  const CompanionRoomSnapshot({
    required this.roomCode,
    required this.hostAddress,
    required this.port,
    required this.phase,
    required this.selectedGameId,
    required this.mood,
    required this.dareCategory,
    required this.members,
    required this.viewerPlayerId,
    required this.expiresAtMillis,
    this.gameState,
  });

  final String roomCode;
  final String hostAddress;
  final int port;
  final CompanionRoomPhase phase;
  final GameId selectedGameId;
  final PartyMood mood;
  final DareCategory dareCategory;
  final List<RoomMember> members;
  final String viewerPlayerId;
  final int expiresAtMillis;

  /// Strictly privacy-projected game payload for [viewerPlayerId], or null in
  /// [CompanionRoomPhase.lobby].
  final Map<String, dynamic>? gameState;

  RoomMember? get viewerMember {
    for (final m in members) {
      if (m.player.id == viewerPlayerId) return m;
    }
    return null;
  }

  RoomMember? get hostMember {
    for (final m in members) {
      if (m.isHost) return m;
    }
    return null;
  }

  bool get isViewerHost => viewerMember?.isHost ?? false;

  int get connectedCount => members.where((m) => m.isConnected).length;

  bool get canStartGame =>
      members.length >= PartyRules.minPlayers &&
      members.length <= PartyRules.maxPlayers;

  List<Player> get players =>
      members.map((m) => m.player).toList(growable: false);

  Player? playerById(String id) {
    for (final m in members) {
      if (m.player.id == id) return m.player;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'roomCode': roomCode,
    'hostAddress': hostAddress,
    'port': port,
    'phase': phase.name,
    'selectedGameId': selectedGameId.name,
    'mood': mood.name,
    'dareCategory': dareCategory.name,
    'members': [for (final m in members) m.toJson()],
    'viewerPlayerId': viewerPlayerId,
    'expiresAtMillis': expiresAtMillis,
    if (gameState != null) 'gameState': gameState,
  };

  factory CompanionRoomSnapshot.fromJson(Map<String, dynamic> json) {
    final gameStateRaw = json['gameState'];
    return CompanionRoomSnapshot(
      roomCode: json['roomCode'] as String,
      hostAddress: json['hostAddress'] as String,
      port: (json['port'] as num).toInt(),
      phase: CompanionRoomPhase.values.byName(json['phase'] as String),
      selectedGameId: GameId.values.byName(json['selectedGameId'] as String),
      mood: PartyMood.values.byName(json['mood'] as String),
      dareCategory: DareCategory.values.byName(json['dareCategory'] as String),
      members: [
        for (final entry in (json['members'] as List<dynamic>))
          RoomMember.fromJson(entry as Map<String, dynamic>),
      ],
      viewerPlayerId: json['viewerPlayerId'] as String,
      expiresAtMillis: (json['expiresAtMillis'] as num).toInt(),
      gameState: gameStateRaw is Map<String, dynamic>
          ? Map<String, dynamic>.unmodifiable(gameStateRaw)
          : null,
    );
  }
}
