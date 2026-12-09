import '../../domain/models/game_definition.dart';

/// The bundled, offline catalogue of MVP games.
///
/// Prompt and word decks live under `assets/games/*.json`.
const List<GameDefinition> gameCatalog = [
  GameDefinition(
    id: GameId.whosThat,
    title: "Who's That?",
    tagline: 'Vote for who fits the prompt. Secretly.',
    summary:
        'A cheeky prompt appears. Everyone privately picks the friend who '
        'fits it best, then the votes are revealed together.',
    howItWorks: [
      'Read the prompt out loud.',
      'Pass the phone. Everyone votes in secret.',
      'Reveal the votes together. No explanations required.',
    ],
    availability: GameAvailability.playable,
  ),
  GameDefinition(
    id: GameId.dareRoulette,
    title: 'Dare Roulette',
    tagline: 'Spin the bottle. Face the dare.',
    summary:
        'Seat your crew around the table and spin the bottle. Whoever it '
        'points to gets a challenge — accept, reroll once, or skip with zero drama.',
    howItWorks: [
      'Pick a category: Chill, Funny, Cheeky or Chaotic.',
      'Hit SPIN and let the bottle choose a player.',
      'Pick one of 3 mystery cards — accept, reroll once, or skip.',
    ],
    availability: GameAvailability.playable,
  ),
  GameDefinition(
    id: GameId.impostor,
    title: 'The Impostor',
    tagline: 'Everyone knows the word. Except one.',
    summary:
        'Everyone gets the same secret word except the impostor, who only '
        'gets a hint. Give clues, argue, then vote.',
    howItWorks: [
      'Pass the phone so everyone privately sees their role.',
      'Take turns giving a short clue.',
      'Vote for the impostor, then let them guess the word.',
    ],
    availability: GameAvailability.playable,
  ),
];

/// Looks up a [GameDefinition] by its [id].
GameDefinition gameById(GameId id) =>
    gameCatalog.firstWhere((game) => game.id == id);
