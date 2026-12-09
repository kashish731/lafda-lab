import 'party_rules.dart';

/// Stable identifiers for the MVP games.
enum GameId { whosThat, dareRoulette, impostor }

/// Whether a game can be played in the current build.
enum GameAvailability { inDevelopment, playable }

/// Static description of a game shown in the catalogue.
///
/// Contains no UI types; visuals are mapped in the presentation layer.
class GameDefinition {
  const GameDefinition({
    required this.id,
    required this.title,
    required this.tagline,
    required this.summary,
    required this.howItWorks,
    this.minPlayers = PartyRules.minPlayers,
    this.maxPlayers = PartyRules.maxPlayers,
    this.availability = GameAvailability.inDevelopment,
  });

  final GameId id;

  /// Working title; final game names are still open.
  final String title;
  final String tagline;
  final String summary;
  final List<String> howItWorks;
  final int minPlayers;
  final int maxPlayers;
  final GameAvailability availability;

  bool get isPlayable => availability == GameAvailability.playable;
}
