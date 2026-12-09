import '../../app/app_config.dart';
import '../../data/local/game_catalog.dart';
import 'game_definition.dart';

/// Immutable record of a real completed game/round saved locally for the
/// cross-game Night Recap. Never fabricated and never uploaded automatically.
class GameRecapEntry {
  const GameRecapEntry({
    required this.id,
    required this.gameId,
    required this.playedAt,
    required this.playerNames,
    required this.roundsPlayed,
    required this.headline,
    required this.highlight,
    this.awardTitle,
    this.awardRecipients = const [],
    this.isCompanionMode = false,
  });

  final String id;
  final GameId gameId;
  final DateTime playedAt;
  final List<String> playerNames;
  final int roundsPlayed;
  final String headline;
  final String highlight;
  final String? awardTitle;
  final List<String> awardRecipients;
  final bool isCompanionMode;

  Map<String, dynamic> toJson() => {
    'id': id,
    'gameId': gameId.name,
    'playedAt': playedAt.millisecondsSinceEpoch,
    'playerNames': playerNames,
    'roundsPlayed': roundsPlayed,
    'headline': headline,
    'highlight': highlight,
    'awardTitle': ?awardTitle,
    'awardRecipients': awardRecipients,
    'isCompanionMode': isCompanionMode,
  };

  factory GameRecapEntry.fromJson(Map<String, dynamic> json) => GameRecapEntry(
    id: json['id'] as String,
    gameId: GameId.values.byName(json['gameId'] as String),
    playedAt: DateTime.fromMillisecondsSinceEpoch(
      (json['playedAt'] as num).toInt(),
    ),
    playerNames: (json['playerNames'] as List<dynamic>).cast<String>(),
    roundsPlayed: (json['roundsPlayed'] as num).toInt(),
    headline: json['headline'] as String,
    highlight: json['highlight'] as String,
    awardTitle: json['awardTitle'] as String?,
    awardRecipients: (json['awardRecipients'] as List<dynamic>? ?? const [])
        .cast<String>(),
    isCompanionMode: json['isCompanionMode'] == true,
  );
}

/// Formats a clean plain-text Night Recap for explicit user-initiated clipboard
/// copying. Never sent or shared automatically.
String formatNightRecapText(List<GameRecapEntry> entries) {
  if (entries.isEmpty) {
    return '${AppConfig.appName} — No games finished yet tonight.';
  }
  final totalRounds = entries.fold<int>(0, (sum, e) => sum + e.roundsPlayed);
  final crew = <String>{for (final e in entries) ...e.playerNames};

  final buffer = StringBuffer()
    ..writeln('${AppConfig.appName} — NIGHT RECAP')
    ..writeln(AppConfig.tagline)
    ..writeln(
      '${entries.length} ${entries.length == 1 ? 'game' : 'games'} · '
      '$totalRounds ${totalRounds == 1 ? 'round' : 'rounds'} · '
      'Crew: ${crew.join(', ')}',
    )
    ..writeln();

  for (final entry in entries) {
    final title = gameById(entry.gameId).title;
    final modeTag = entry.isCompanionMode ? 'Wi-Fi' : 'Pass the Phone';
    buffer.writeln('• $title ($modeTag): ${entry.headline}');
    buffer.writeln('  ${entry.highlight}');
    if (entry.awardTitle != null && entry.awardRecipients.isNotEmpty) {
      buffer.writeln(
        '  Award — ${entry.awardTitle}: ${entry.awardRecipients.join(', ')}',
      );
    }
  }
  return buffer.toString().trimRight();
}
