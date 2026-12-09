import 'package:flutter/foundation.dart';

import '../data/local/app_preferences_repository.dart';
import '../domain/models/dare_category.dart';
import '../domain/models/game_definition.dart';
import '../domain/models/party_mood.dart';
import '../domain/models/party_session.dart';
import '../domain/models/play_mode.dart';
import '../domain/models/player.dart';
import '../domain/models/player_roster.dart';

/// Owns the in-memory [PartySession] across setup, lobby, and gameplay.
///
/// Nothing is persisted remotely or uploaded; state resets when the app closes
/// or [resetSession] is called.
class PartySessionController extends ChangeNotifier {
  PartySessionController({this.preferences});

  final AppPreferencesRepository? preferences;
  PartySession _session = const PartySession();
  int _nextPlayerId = 1;
  bool _hasUserChangedVibe = false;

  /// Applies saved local default vibe on cold start if the user hasn't picked
  /// one yet in this session.
  void hydratePreferences({
    required PartyMood mood,
    required DareCategory dareCategory,
  }) {
    if (_hasUserChangedVibe) return;
    if (_session.mood == mood && _session.dareCategory == dareCategory) return;
    _session = _session.copyWith(mood: mood, dareCategory: dareCategory);
    notifyListeners();
  }

  PartySession get session => _session;
  PlayerRoster get roster => _session.roster;
  PlayMode get playMode => _session.playMode;
  GameId get selectedGameId => _session.selectedGameId;
  PartyMood get mood => _session.mood;
  DareCategory get dareCategory => _session.dareCategory;

  /// Picks the next unused avatar index (0..7) so players look distinct.
  int nextSuggestedAvatarIndex() {
    final used = _session.roster.players.map((p) => p.avatarIndex).toSet();
    for (var i = 0; i < 8; i++) {
      if (!used.contains(i)) return i;
    }
    return _session.roster.count % 8;
  }

  /// Adds a player, or returns the reason the nickname was rejected.
  NicknameIssue? addPlayer(String rawNickname, {int? avatarIndex}) {
    final issue = _session.roster.validate(rawNickname);
    if (issue != null) return issue;
    final newPlayer = Player(
      id: 'player-${_nextPlayerId++}',
      nickname: PlayerRoster.normalise(rawNickname),
      avatarIndex: avatarIndex ?? nextSuggestedAvatarIndex(),
    );
    final updatedRoster = _session.roster.withPlayer(newPlayer);
    final hostId = _session.hostPlayerId ?? newPlayer.id;
    _session = _session.copyWith(roster: updatedRoster, hostPlayerId: hostId);
    notifyListeners();
    return null;
  }

  /// Updates an existing player's nickname and/or avatar.
  NicknameIssue? updatePlayer({
    required String playerId,
    required String rawNickname,
    int? avatarIndex,
  }) {
    final existing = _session.roster.players
        .where((p) => p.id == playerId)
        .firstOrNull;
    if (existing == null) return null;

    final issue = _session.roster.validate(
      rawNickname,
      excludingPlayerId: playerId,
    );
    if (issue != null) return issue;

    final updated = existing.copyWith(
      nickname: PlayerRoster.normalise(rawNickname),
      avatarIndex: avatarIndex ?? existing.avatarIndex,
    );
    _session = _session.copyWith(
      roster: _session.roster.replacingPlayer(updated),
    );
    notifyListeners();
    return null;
  }

  void removePlayer(String playerId) {
    final updatedRoster = _session.roster.withoutPlayer(playerId);
    if (updatedRoster.count == _session.roster.count) return;

    final removingHost = _session.hostPlayerId == playerId;
    final nextHost = updatedRoster.isEmpty
        ? null
        : (removingHost
              ? updatedRoster.players.first.id
              : _session.hostPlayerId);

    _session = _session.copyWith(
      roster: updatedRoster,
      hostPlayerId: nextHost,
      clearHost: nextHost == null,
    );
    notifyListeners();
  }

  void setHost(String playerId) {
    if (!_session.roster.players.any((p) => p.id == playerId)) return;
    if (_session.hostPlayerId == playerId) return;
    _session = _session.copyWith(hostPlayerId: playerId);
    notifyListeners();
  }

  /// Ignores modes that are not available in this build.
  void selectPlayMode(PlayMode mode) {
    if (!mode.isAvailable || mode == _session.playMode) return;
    _session = _session.copyWith(playMode: mode);
    notifyListeners();
  }

  void selectGame(GameId gameId) {
    if (gameId == _session.selectedGameId) return;
    _session = _session.copyWith(selectedGameId: gameId);
    notifyListeners();
  }

  void selectMood(PartyMood mood) {
    _hasUserChangedVibe = true;
    if (mood == _session.mood) return;
    final matchedDare = switch (mood) {
      PartyMood.chill => DareCategory.chill,
      PartyMood.cheeky => DareCategory.cheeky,
      PartyMood.chaotic => DareCategory.chaotic,
    };
    _session = _session.copyWith(mood: mood, dareCategory: matchedDare);
    preferences?.setDefaultMood(mood);
    preferences?.setDefaultDareCategory(matchedDare);
    notifyListeners();
  }

  void selectDareCategory(DareCategory category) {
    _hasUserChangedVibe = true;
    if (category == _session.dareCategory) return;
    _session = _session.copyWith(dareCategory: category);
    preferences?.setDefaultDareCategory(category);
    notifyListeners();
  }

  void resetSession() {
    _session = const PartySession();
    notifyListeners();
  }
}
