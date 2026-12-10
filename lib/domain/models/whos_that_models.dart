import 'player.dart';
import 'prompts.dart';

/// Lightweight playful group reactions after a *Who's That?* reveal.
enum WhosThatReaction {
  soTrue(emoji: '😂', label: "THAT'S SO TRUE"),
  absolutelyNot(emoji: '😭', label: 'ABSOLUTELY NOT'),
  iconic(emoji: '🔥', label: 'ICONIC'),
  weKnewIt(emoji: '👀', label: 'WE KNEW IT');

  const WhosThatReaction({required this.emoji, required this.label});

  final String emoji;
  final String label;

  String get displayLabel => '$emoji $label';
}

/// Optional playful verdict given by the group after a player defends
/// themselves out loud.
enum WhosThatDefenseVerdict {
  forgiven(id: 'forgiven', emoji: '😇', label: 'FORGIVEN'),
  guilty(id: 'guilty', emoji: '🚨', label: 'GUILTY'),
  ownedIt(id: 'ownedIt', emoji: '👑', label: 'OWNED IT');

  const WhosThatDefenseVerdict({
    required this.emoji,
    required this.label,
    required this.id,
  });

  final String id;
  final String emoji;
  final String label;

  String get displayLabel => '$emoji $label';
}

/// Immutable result of a single completed *Who's That?* round.
///
/// Contains only aggregated totals — never individual voter-to-candidate maps.
class WhosThatRoundResult {
  const WhosThatRoundResult({
    required this.roundNumber,
    required this.prompt,
    required this.tallies,
    required this.winners,
    required this.isUnanimous,
    this.reaction,
    this.defenseUsed = false,
    this.defenseVerdict,
  });

  final int roundNumber;
  final WhosThatPrompt prompt;
  final List<PlayerVoteTally> tallies;
  final List<Player> winners;

  /// True when every voter in the round selected the same single player.
  final bool isUnanimous;
  final WhosThatReaction? reaction;
  final bool defenseUsed;
  final WhosThatDefenseVerdict? defenseVerdict;

  bool get isTie => winners.length > 1;

  WhosThatRoundResult copyWith({
    WhosThatReaction? reaction,
    bool? defenseUsed,
    WhosThatDefenseVerdict? defenseVerdict,
  }) => WhosThatRoundResult(
    roundNumber: roundNumber,
    prompt: prompt,
    tallies: tallies,
    winners: winners,
    isUnanimous: isUnanimous,
    reaction: reaction ?? this.reaction,
    defenseUsed: defenseUsed ?? this.defenseUsed,
    defenseVerdict: defenseVerdict ?? this.defenseVerdict,
  );
}

/// Data-backed end-of-game superlative derived strictly from real round totals.
class WhosThatAward {
  const WhosThatAward({
    required this.title,
    required this.subtitle,
    required this.recipients,
  });

  final String title;
  final String subtitle;
  final List<Player> recipients;

  String get recipientNames => recipients.map((p) => p.nickname).join(' & ');
}

/// Aggregated five-round summary computed by [WhosThatEngine].
class WhosThatGameSummary {
  const WhosThatGameSummary({
    required this.completedRounds,
    required this.totalVotesCast,
    required this.tiedRounds,
    required this.unanimousRounds,
    required this.standings,
    required this.awards,
    required this.history,
  });

  final int completedRounds;
  final int totalVotesCast;
  final int tiedRounds;
  final int unanimousRounds;
  final List<PlayerVoteTally> standings;
  final List<WhosThatAward> awards;
  final List<WhosThatRoundResult> history;
}
