/// Optional vibe / intensity chosen by the group in the lobby.
///
/// Matches the three prompt tiers in `PROJECT_BRIEF.md` while keeping every
/// tier respectful, non-explicit, and safe for a living-room hangout.
enum PartyMood {
  chill(label: 'Chill', description: 'Low-pressure, silly warm-ups.'),
  cheeky(
    label: 'Cheeky',
    description: 'Witty adult humour and harmless awkwardness.',
  ),
  chaotic(
    label: 'Chaotic',
    description: 'Big energy, impressions and bold performances.',
  );

  const PartyMood({required this.label, required this.description});

  final String label;
  final String description;
}
