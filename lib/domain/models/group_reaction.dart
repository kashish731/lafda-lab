/// Lightweight group reaction selected after a completed dare.
enum GroupReaction {
  legendary(emoji: '😂', label: 'LEGENDARY'),
  iconic(emoji: '🔥', label: 'ICONIC'),
  chaotic(emoji: '😭', label: 'CHAOTIC');

  const GroupReaction({required this.emoji, required this.label});

  final String emoji;
  final String label;

  String get displayLabel => '$emoji $label';
}
