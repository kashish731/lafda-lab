import 'player.dart';
import 'prompts.dart';

/// A single recorded clue turn during The Impostor's clue phase.
///
/// Never stores role or secret-word information so it is safe to render in the
/// shared clue history and discussion views.
class ImpostorClueTurn {
  const ImpostorClueTurn({
    required this.player,
    required this.lapNumber,
    required this.turnNumber,
    this.note,
  });

  final Player player;
  final int lapNumber;
  final int turnNumber;

  /// Optional short spoken/typed clue summary entered by the group.
  final String? note;
}

/// A playful, strictly data-backed award derived from recorded round results.
class ImpostorAward {
  const ImpostorAward({
    required this.title,
    required this.subtitle,
    required this.recipients,
  });

  final String title;
  final String subtitle;
  final List<Player> recipients;
}

/// Immutable snapshot of a completed round of The Impostor.
class ImpostorRoundRecord {
  const ImpostorRoundRecord({
    required this.roundNumber,
    required this.category,
    required this.secretWord,
    required this.impostorHint,
    required this.impostor,
    required this.wasCaughtByVote,
    required this.wasTieVote,
    required this.accusedPlayers,
    required this.guessedWord,
    required this.didImpostorWin,
    required this.tallies,
    required this.clueTurns,
    required this.awards,
  });

  final int roundNumber;
  final String category;
  final String secretWord;
  final String impostorHint;
  final Player impostor;
  final bool wasCaughtByVote;
  final bool wasTieVote;
  final List<Player> accusedPlayers;
  final String? guessedWord;
  final bool didImpostorWin;
  final List<PlayerVoteTally> tallies;
  final List<ImpostorClueTurn> clueTurns;
  final List<ImpostorAward> awards;

  int get totalVotesCast =>
      tallies.fold<int>(0, (sum, entry) => sum + entry.votes);
}
