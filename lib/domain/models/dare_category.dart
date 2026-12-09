/// Dare Roulette prompt categories selectable before and during play.
enum DareCategory {
  chill(
    label: 'Chill',
    intensityLabel: 'Low-key',
    intensityLevel: 1,
    description: 'Relaxed, easygoing challenges.',
  ),
  funny(
    label: 'Funny',
    intensityLabel: 'Playful',
    intensityLevel: 2,
    description: 'Silly performances and ridiculous situations.',
  ),
  cheeky(
    label: 'Cheeky',
    intensityLabel: 'Bold',
    intensityLevel: 3,
    description: 'Playful, slightly embarrassing and humorous challenges.',
  ),
  chaotic(
    label: 'Chaotic',
    intensityLabel: 'Wild',
    intensityLevel: 4,
    description: 'Unexpected, dramatic and entertaining challenges.',
  );

  const DareCategory({
    required this.label,
    required this.intensityLabel,
    required this.intensityLevel,
    required this.description,
  });

  final String label;
  final String intensityLabel;

  /// 1 (most relaxed) to 4 (highest energy).
  final int intensityLevel;
  final String description;
}

/// Parses a [DareCategory] name from JSON.
DareCategory parseDareCategory(String raw) {
  final normalised = raw.trim().toLowerCase();
  for (final category in DareCategory.values) {
    if (category.name == normalised) return category;
  }
  throw FormatException('Unknown dare category "$raw".');
}

/// Safely parses a [DareCategory], returning [fallback] if [raw] is unrecognised.
DareCategory parseDareCategoryOrFallback(
  String? raw, {
  DareCategory fallback = DareCategory.funny,
}) {
  if (raw == null || raw.trim().isEmpty) return fallback;
  final normalised = raw.trim().toLowerCase();
  for (final category in DareCategory.values) {
    if (category.name == normalised) return category;
  }
  return fallback;
}
