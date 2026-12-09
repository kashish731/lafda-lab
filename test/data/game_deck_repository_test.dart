import 'package:flutter_test/flutter_test.dart';
import 'package:party_games_app/data/local/game_deck_repository.dart';
import 'package:party_games_app/domain/models/dare_category.dart';
import 'package:party_games_app/domain/models/party_mood.dart';

/// Keywords disallowed by the product safety and privacy policy (alcohol,
/// passwords, private messages/photos, physical contact, finances).
final _disallowedPattern = RegExp(
  r'\b(drink|drinking|drunk|alcohol|beer|wine\s+shot|shots|tequila|vodka|'
  r'password|passcode|unlock\s+your\s+phone|bank\s+balance|salary|'
  r'kiss|strip|nude|naked|dm\s+your)\b',
  caseSensitive: false,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameDeckRepository repository;

  setUp(() {
    repository = GameDeckRepository();
  });

  test(
    "Who's That? JSON deck loads, covers all moods, and passes policy",
    () async {
      final prompts = await repository.loadWhosThatPrompts();
      expect(prompts.length, greaterThanOrEqualTo(30));

      final ids = prompts.map((p) => p.id).toSet();
      expect(ids.length, prompts.length, reason: 'Prompt IDs must be unique');

      for (final mood in PartyMood.values) {
        expect(
          prompts.where((p) => p.mood == mood).length,
          greaterThanOrEqualTo(8),
          reason: 'Expected >= 8 prompts for ${mood.name}',
        );
      }

      for (final prompt in prompts) {
        expect(
          _disallowedPattern.hasMatch(prompt.text),
          isFalse,
          reason: 'Policy check failed on ${prompt.id}: ${prompt.text}',
        );
      }
    },
  );

  test(
    'Dare Roulette JSON deck loads all 4 categories and passes policy',
    () async {
      final dares = await repository.loadDarePrompts();
      expect(dares.length, greaterThanOrEqualTo(48));

      final ids = dares.map((d) => d.id).toSet();
      expect(ids.length, dares.length, reason: 'Dare IDs must be unique');

      for (final category in DareCategory.values) {
        expect(
          dares.where((d) => d.category == category).length,
          greaterThanOrEqualTo(12),
          reason: 'Expected >= 12 dares for ${category.name}',
        );
      }

      for (final dare in dares) {
        expect(
          _disallowedPattern.hasMatch(dare.text),
          isFalse,
          reason: 'Policy check failed on ${dare.id}: ${dare.text}',
        );
      }
    },
  );

  test(
    'Impostor JSON deck loads, covers all moods, and has valid decoys',
    () async {
      final packs = await repository.loadImpostorPacks();
      expect(packs.length, greaterThanOrEqualTo(24));

      final ids = packs.map((p) => p.id).toSet();
      expect(ids.length, packs.length, reason: 'Pack IDs must be unique');

      for (final mood in PartyMood.values) {
        expect(
          packs.where((p) => p.mood == mood).length,
          greaterThanOrEqualTo(6),
          reason: 'Expected >= 6 packs for ${mood.name}',
        );
      }

      for (final pack in packs) {
        expect(pack.decoys.length, greaterThanOrEqualTo(5));
        final lowerSecret = pack.secretWord.toLowerCase();
        expect(
          pack.decoys.any((d) => d.toLowerCase() == lowerSecret),
          isFalse,
          reason: 'Decoys in ${pack.id} must not duplicate secretWord',
        );
        expect(
          _disallowedPattern.hasMatch(
            '${pack.category} ${pack.hint} ${pack.secretWord}',
          ),
          isFalse,
          reason: 'Policy check failed on ${pack.id}',
        );
      }
    },
  );
}
