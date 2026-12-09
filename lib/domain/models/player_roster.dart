import 'party_rules.dart';
import 'player.dart';

/// Why a nickname could not be added or updated in a [PlayerRoster].
enum NicknameIssue { empty, tooLong, duplicate, rosterFull }

/// Immutable list of players with the party's 3–8 player rules.
///
/// Pure Dart: no Flutter imports, so it can be unit tested and reused by any
/// play mode.
class PlayerRoster {
  const PlayerRoster([this.players = const []]);

  final List<Player> players;

  int get count => players.length;

  bool get isEmpty => players.isEmpty;

  bool get isFull => count >= PartyRules.maxPlayers;

  /// True when the roster satisfies the 3–8 player range.
  bool get isValid =>
      count >= PartyRules.minPlayers && count <= PartyRules.maxPlayers;

  /// How many more players are needed to reach the minimum.
  int get playersNeeded =>
      count >= PartyRules.minPlayers ? 0 : PartyRules.minPlayers - count;

  /// Trims and collapses internal whitespace.
  static String normalise(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Returns the reason [raw] cannot be saved, or `null` if acceptable.
  ///
  /// When editing an existing player, pass [excludingPlayerId] so their own
  /// current nickname does not trigger a duplicate error or roster-full cap.
  NicknameIssue? validate(String raw, {String? excludingPlayerId}) {
    final nickname = normalise(raw);
    if (excludingPlayerId == null && isFull) return NicknameIssue.rosterFull;
    if (nickname.isEmpty) return NicknameIssue.empty;
    // Count code points so emoji are not penalised as two characters.
    if (nickname.runes.length > PartyRules.maxNicknameLength) {
      return NicknameIssue.tooLong;
    }
    final lower = nickname.toLowerCase();
    final hasDuplicate = players.any(
      (p) => p.id != excludingPlayerId && p.nickname.toLowerCase() == lower,
    );
    if (hasDuplicate) {
      return NicknameIssue.duplicate;
    }
    return null;
  }

  /// Returns a new roster with [player] appended.
  PlayerRoster withPlayer(Player player) =>
      PlayerRoster(List.unmodifiable([...players, player]));

  /// Returns a new roster with the player matching [updated.id] replaced.
  PlayerRoster replacingPlayer(Player updated) => PlayerRoster(
    List.unmodifiable([
      for (final player in players)
        if (player.id == updated.id) updated else player,
    ]),
  );

  /// Returns a new roster without the player whose id is [playerId].
  PlayerRoster withoutPlayer(String playerId) =>
      PlayerRoster(List.unmodifiable(players.where((p) => p.id != playerId)));
}
