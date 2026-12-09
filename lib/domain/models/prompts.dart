import 'dare_category.dart';
import 'party_mood.dart';
import 'player.dart';

/// Parses a [PartyMood] name from JSON (e.g. `"chill"`).
PartyMood parsePartyMood(String raw) {
  for (final mood in PartyMood.values) {
    if (mood.name == raw) return mood;
  }
  throw FormatException('Unknown party mood "$raw".');
}

/// Common contract for mood-tagged deck items.
abstract interface class HasMood {
  String get id;
  PartyMood get mood;
}

/// Prompt entry for *Who's That?*.
class WhosThatPrompt implements HasMood {
  const WhosThatPrompt({
    required this.id,
    required this.mood,
    required this.text,
  });

  factory WhosThatPrompt.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    final text = (json['text'] as String?)?.trim() ?? '';
    if (id.isEmpty || text.isEmpty) {
      throw const FormatException("Who's That? prompt requires id and text.");
    }
    return WhosThatPrompt(
      id: id,
      mood: parsePartyMood(json['mood'] as String),
      text: text,
    );
  }

  @override
  final String id;
  @override
  final PartyMood mood;
  final String text;
}

/// Challenge entry for *Dare Roulette*, supporting all four [DareCategory]
/// levels: Chill, Funny, Cheeky, and Chaotic.
class DarePrompt {
  const DarePrompt({
    required this.id,
    required this.category,
    required this.text,
    this.durationSeconds,
  });

  factory DarePrompt.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    final text = (json['text'] as String?)?.trim() ?? '';
    final rawCategory = (json['category'] ?? json['mood']) as String?;
    final rawDuration = json['durationSeconds'];
    final duration = rawDuration is int && rawDuration > 0 ? rawDuration : null;
    if (id.isEmpty || text.isEmpty || rawCategory == null) {
      throw const FormatException(
        'Dare prompt requires id, category and text.',
      );
    }
    return DarePrompt(
      id: id,
      category: parseDareCategory(rawCategory),
      text: text,
      durationSeconds: duration,
    );
  }

  final String id;
  final DareCategory category;
  final String text;

  /// Optional countdown duration in seconds, present only for timed dares.
  final int? durationSeconds;

  bool get hasTimer => durationSeconds != null && durationSeconds! > 0;
}

/// Word pack for *The Impostor*.
class ImpostorPack implements HasMood {
  const ImpostorPack({
    required this.id,
    required this.mood,
    required this.category,
    required this.hint,
    required this.secretWord,
    required this.decoys,
  });

  factory ImpostorPack.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    final category = (json['category'] as String?)?.trim() ?? '';
    final hint = (json['hint'] as String?)?.trim() ?? '';
    final secretWord = (json['secretWord'] as String?)?.trim() ?? '';
    final rawDecoys = (json['decoys'] as List<dynamic>? ?? const [])
        .map((e) => (e as String).trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);

    if (id.isEmpty ||
        category.isEmpty ||
        hint.isEmpty ||
        secretWord.isEmpty ||
        rawDecoys.length < 3) {
      throw FormatException('Invalid ImpostorPack "$id".');
    }

    return ImpostorPack(
      id: id,
      mood: parsePartyMood(json['mood'] as String),
      category: category,
      hint: hint,
      secretWord: secretWord,
      decoys: rawDecoys,
    );
  }

  @override
  final String id;
  @override
  final PartyMood mood;
  final String category;
  final String hint;
  final String secretWord;
  final List<String> decoys;
}

/// Aggregated vote count for a player without exposing individual voters.
class PlayerVoteTally {
  const PlayerVoteTally({required this.player, required this.votes});

  final Player player;
  final int votes;
}
