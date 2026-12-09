import 'dare_category.dart';
import 'game_definition.dart';
import 'party_mood.dart';
import 'play_mode.dart';
import 'player.dart';
import 'player_roster.dart';

/// Immutable snapshot of the group's pre-game configuration.
///
/// Pure Dart: holds play mode, roster, host, chosen game, vibe, and dare
/// category without UI or backend dependencies.
class PartySession {
  const PartySession({
    this.playMode = PlayMode.passThePhone,
    this.roster = const PlayerRoster(),
    this.hostPlayerId,
    this.selectedGameId = GameId.whosThat,
    this.mood = PartyMood.chill,
    this.dareCategory = DareCategory.funny,
  });

  final PlayMode playMode;
  final PlayerRoster roster;
  final String? hostPlayerId;
  final GameId selectedGameId;
  final PartyMood mood;
  final DareCategory dareCategory;

  /// True when the session has a supported play mode and 3–8 players.
  bool get canEnterLobby => playMode.isAvailable && roster.isValid;

  /// The active host player, defaulting to the first player in the roster.
  Player? get hostPlayer {
    if (roster.isEmpty) return null;
    if (hostPlayerId != null) {
      for (final player in roster.players) {
        if (player.id == hostPlayerId) return player;
      }
    }
    return roster.players.first;
  }

  bool isHost(String playerId) => hostPlayer?.id == playerId;

  PartySession copyWith({
    PlayMode? playMode,
    PlayerRoster? roster,
    String? hostPlayerId,
    bool clearHost = false,
    GameId? selectedGameId,
    PartyMood? mood,
    DareCategory? dareCategory,
  }) {
    return PartySession(
      playMode: playMode ?? this.playMode,
      roster: roster ?? this.roster,
      hostPlayerId: clearHost ? null : (hostPlayerId ?? this.hostPlayerId),
      selectedGameId: selectedGameId ?? this.selectedGameId,
      mood: mood ?? this.mood,
      dareCategory: dareCategory ?? this.dareCategory,
    );
  }
}
