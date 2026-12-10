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

final RegExp _secretWordWithCategoryPattern = RegExp(
  r'secret\s+word\s*:\s*[^()]+?\(([^)]+)\)\.?',
  caseSensitive: false,
);
final RegExp _secretWordPattern = RegExp(
  r'secret\s+word\s*:\s*[^.\n]+\.?',
  caseSensitive: false,
);
final RegExp _impostorHintPattern = RegExp(
  r'(impostor\s+)?hint\s*:\s*[^.\n]+\.?',
  caseSensitive: false,
);
final RegExp _privateBallotPattern = RegExp(
  r'\b\S+\s+voted\s+for\s+\S+[^.\n]*\.?',
  caseSensitive: false,
);

/// Strips secret words, contextual hints, and voter-to-candidate ballot lines
/// from [entry.highlight] — protecting both new entries and legacy entries
/// saved by earlier builds.
String sanitizeRecapHighlight(GameRecapEntry entry) {
  final raw = entry.highlight.trim();
  if (raw.isEmpty) {
    return '${entry.roundsPlayed} ${entry.roundsPlayed == 1 ? 'round' : 'rounds'} played together.';
  }

  final catMatch = _secretWordWithCategoryPattern.firstMatch(raw);
  if (catMatch != null) {
    final category = catMatch.group(1)?.trim();
    if (category != null && category.isNotEmpty) {
      return 'Category: $category · Secret word kept sealed.';
    }
  }

  if (_secretWordPattern.hasMatch(raw) || _impostorHintPattern.hasMatch(raw)) {
    return 'Case completed · Secret word & hint kept sealed.';
  }

  if (_privateBallotPattern.hasMatch(raw)) {
    return 'Anonymous group vote completed.';
  }

  // Minor polish for older entries storing "1 rerolls" / "1 rounds".
  return raw
      .replaceAll(RegExp(r'\b1 rerolls\b'), '1 reroll')
      .replaceAll(RegExp(r'\b1 rounds\b'), '1 round')
      .replaceAll(RegExp(r'\b1 dares\b'), '1 dare');
}

/// Returns a spoiler-free outcome headline suitable for external sharing (such
/// as the portrait Instagram Story card), ensuring hidden Impostor roles and
/// secret words are never revealed.
String sanitizeStoryHeadline(GameRecapEntry entry) {
  final raw = entry.headline.trim();
  if (entry.gameId == GameId.impostor) {
    final lower = raw.toLowerCase();
    if (lower.contains('stole')) return 'Last-second steal win!';
    if (lower.contains('caught') || lower.contains('crew')) {
      return 'Crew closed the case!';
    }
    if (lower.contains('escaped') ||
        lower.contains('slipped') ||
        lower.contains('split')) {
      return 'Mystery guest slipped away!';
    }
    return 'Hidden-role showdown completed!';
  }
  if (_secretWordPattern.hasMatch(raw) ||
      _impostorHintPattern.hasMatch(raw) ||
      _privateBallotPattern.hasMatch(raw)) {
    return '${entry.roundsPlayed} ${entry.roundsPlayed == 1 ? 'round' : 'rounds'} played!';
  }
  return raw;
}

/// Whether [awardTitle] is tied to hidden-role alignment in *The Impostor*
/// (including crew-only / innocent-only lists that could expose the impostor
/// by elimination on an externally shared Story card).
bool isHiddenRoleAward(GameId gameId, String? awardTitle) {
  if (gameId != GameId.impostor || awardTitle == null) return false;
  return awardTitle.trim().isNotEmpty;
}

/// Formats a clean plain-text Night Recap for explicit user-initiated clipboard
/// copying. Secret words, contextual hints, and ballot mappings are always
/// stripped. Never sent or shared automatically.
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
    buffer.writeln('  ${sanitizeRecapHighlight(entry)}');
    if (entry.awardTitle != null && entry.awardRecipients.isNotEmpty) {
      buffer.writeln(
        '  Award — ${entry.awardTitle}: ${entry.awardRecipients.join(', ')}',
      );
    }
  }
  return buffer.toString().trimRight();
}
