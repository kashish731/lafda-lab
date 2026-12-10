import '../../../data/local/game_catalog.dart';
import '../../../domain/models/game_definition.dart';
import '../../../domain/models/night_recap.dart';

/// Aggregated player award record derived strictly from saved [GameRecapEntry]
/// items.
class PlayerAchievementSummary {
  const PlayerAchievementSummary({
    required this.nickname,
    required this.avatarSeed,
    required this.awardTitles,
    required this.gamesAppeared,
  });

  final String nickname;
  final int avatarSeed;
  final List<String> awardTitles;
  final int gamesAppeared;

  int get awardCount => awardTitles.length;
}

/// Game-attributed award moment displayed in the Night Recap honours shelf.
class RecapAwardMoment {
  const RecapAwardMoment({
    required this.gameId,
    required this.title,
    required this.recipients,
    required this.playedAt,
    required this.revealsHiddenRole,
  });

  final GameId gameId;
  final String title;
  final List<String> recipients;
  final DateTime playedAt;
  final bool revealsHiddenRole;
}

/// Share-count slice for the cross-game mix breakdown bar.
class GameMixSlice {
  const GameMixSlice({
    required this.gameId,
    required this.title,
    required this.sessions,
    required this.rounds,
  });

  final GameId gameId;
  final String title;
  final int sessions;
  final int rounds;
}

/// Pure-Dart aggregator powering the Night Recap vault and portrait Story share
/// card using exclusively recorded, real local sessions.
class NightRecapAnalytics {
  const NightRecapAnalytics({
    required this.totalGames,
    required this.totalRounds,
    required this.crew,
    required this.gameMix,
    required this.achievements,
    required this.awards,
    required this.storySafeAwards,
  });

  factory NightRecapAnalytics.fromEntries(List<GameRecapEntry> entries) {
    final totalGames = entries.length;
    final totalRounds = entries.fold<int>(0, (sum, e) => sum + e.roundsPlayed);

    final crewDisplay = <String, String>{};
    final crewOrder = <String>[];
    final gamesCountByKey = <String, int>{};
    final awardTitlesByKey = <String, List<String>>{};
    final awards = <RecapAwardMoment>[];

    void touchPlayer(String raw) {
      final cleaned = raw.trim();
      if (cleaned.isEmpty) return;
      final key = cleaned.toLowerCase();
      if (!crewDisplay.containsKey(key)) {
        crewDisplay[key] = cleaned;
        crewOrder.add(key);
      }
    }

    for (final entry in entries) {
      final seenInGame = <String>{};
      for (final name in entry.playerNames) {
        touchPlayer(name);
        final key = name.trim().toLowerCase();
        if (key.isNotEmpty && seenInGame.add(key)) {
          gamesCountByKey[key] = (gamesCountByKey[key] ?? 0) + 1;
        }
      }
      final title = entry.awardTitle?.trim();
      if (title != null &&
          title.isNotEmpty &&
          entry.awardRecipients.isNotEmpty) {
        final moment = RecapAwardMoment(
          gameId: entry.gameId,
          title: title,
          recipients: List.unmodifiable(entry.awardRecipients),
          playedAt: entry.playedAt,
          revealsHiddenRole: isHiddenRoleAward(entry.gameId, title),
        );
        awards.add(moment);
        for (final winner in entry.awardRecipients) {
          touchPlayer(winner);
          final key = winner.trim().toLowerCase();
          if (key.isEmpty) continue;
          final list = awardTitlesByKey.putIfAbsent(key, () => []);
          if (!list.contains(title)) {
            list.add(title);
          }
        }
      }
    }

    final gameMix = <GameMixSlice>[
      for (final game in gameCatalog)
        if (entries.any((e) => e.gameId == game.id))
          GameMixSlice(
            gameId: game.id,
            title: game.title,
            sessions: entries.where((e) => e.gameId == game.id).length,
            rounds: entries
                .where((e) => e.gameId == game.id)
                .fold<int>(0, (sum, e) => sum + e.roundsPlayed),
          ),
    ]..sort((a, b) => b.sessions.compareTo(a.sessions));

    final achievements =
        <PlayerAchievementSummary>[
          for (var i = 0; i < crewOrder.length; i++)
            if ((awardTitlesByKey[crewOrder[i]]?.length ?? 0) > 0)
              PlayerAchievementSummary(
                nickname: crewDisplay[crewOrder[i]]!,
                avatarSeed: i,
                awardTitles: List.unmodifiable(awardTitlesByKey[crewOrder[i]]!),
                gamesAppeared: gamesCountByKey[crewOrder[i]] ?? 1,
              ),
        ]..sort((a, b) {
          final byAwards = b.awardCount.compareTo(a.awardCount);
          if (byAwards != 0) return byAwards;
          return b.gamesAppeared.compareTo(a.gamesAppeared);
        });

    final storySafeAwards = awards
        .where((award) => !award.revealsHiddenRole)
        .toList(growable: false);

    return NightRecapAnalytics(
      totalGames: totalGames,
      totalRounds: totalRounds,
      crew: List.unmodifiable([for (final key in crewOrder) crewDisplay[key]!]),
      gameMix: List.unmodifiable(gameMix),
      achievements: List.unmodifiable(achievements),
      awards: List.unmodifiable(awards),
      storySafeAwards: List.unmodifiable(storySafeAwards),
    );
  }

  final int totalGames;
  final int totalRounds;
  final List<String> crew;
  final List<GameMixSlice> gameMix;
  final List<PlayerAchievementSummary> achievements;
  final List<RecapAwardMoment> awards;
  final List<RecapAwardMoment> storySafeAwards;

  GameMixSlice? get favouriteGame => gameMix.length >= 2 ? gameMix.first : null;

  /// Honest display headline keyed strictly to real played-session counts.
  String get wrappedHeadline {
    if (gameMix.length >= 3) return 'Full lab rotation.';
    if (totalRounds >= 12) return 'Unfiltered chaos night.';
    if (totalGames >= 3) return 'One for the group chat.';
    if (totalGames == 2) return 'Double feature night.';
    return 'First core memory unlocked.';
  }

  /// Deterministic avatar colour/asset slot aligned to [crew] ordering.
  int avatarIndexFor(String nickname) {
    final idx = crew.indexWhere(
      (name) => name.toLowerCase() == nickname.trim().toLowerCase(),
    );
    return idx >= 0 ? idx : nickname.hashCode.abs();
  }
}

/// Formats a local 24-hour `HH:MM` clock badge without requiring `intl`.
String formatRecapClock(DateTime timestamp) {
  final h = timestamp.hour.toString().padLeft(2, '0');
  final m = timestamp.minute.toString().padLeft(2, '0');
  return '$h:$m';
}
