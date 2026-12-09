import 'package:flutter_test/flutter_test.dart';
import 'package:party_games_app/domain/models/party_rules.dart';
import 'package:party_games_app/domain/models/player.dart';
import 'package:party_games_app/domain/models/player_roster.dart';

PlayerRoster rosterOf(int count) {
  var roster = const PlayerRoster();
  for (var i = 0; i < count; i++) {
    roster = roster.withPlayer(Player(id: 'p$i', nickname: 'Player $i'));
  }
  return roster;
}

void main() {
  group('PlayerRoster 3–8 player rule', () {
    test('is invalid below the minimum', () {
      for (var n = 0; n < PartyRules.minPlayers; n++) {
        expect(rosterOf(n).isValid, isFalse, reason: '$n players');
      }
      expect(rosterOf(1).playersNeeded, 2);
    });

    test('is valid from 3 to 8 players', () {
      for (var n = PartyRules.minPlayers; n <= PartyRules.maxPlayers; n++) {
        expect(rosterOf(n).isValid, isTrue, reason: '$n players');
        expect(rosterOf(n).playersNeeded, 0);
      }
    });

    test('is full at 8 and rejects a ninth player', () {
      final roster = rosterOf(PartyRules.maxPlayers);
      expect(roster.isFull, isTrue);
      expect(roster.validate('One more'), NicknameIssue.rosterFull);
    });
  });

  group('PlayerRoster nickname validation', () {
    const roster = PlayerRoster([Player(id: 'a', nickname: 'Sam')]);

    test('rejects empty or whitespace-only nicknames', () {
      expect(roster.validate(''), NicknameIssue.empty);
      expect(roster.validate('   '), NicknameIssue.empty);
    });

    test('rejects duplicates case-insensitively after trimming', () {
      expect(roster.validate('  sAm '), NicknameIssue.duplicate);
    });

    test('rejects nicknames longer than the limit', () {
      expect(
        roster.validate('x' * (PartyRules.maxNicknameLength + 1)),
        NicknameIssue.tooLong,
      );
      expect(roster.validate('x' * PartyRules.maxNicknameLength), isNull);
    });

    test('accepts a new nickname and normalises whitespace', () {
      expect(roster.validate('Big   Mo'), isNull);
      expect(PlayerRoster.normalise('  Big   Mo  '), 'Big Mo');
    });

    test('withoutPlayer removes only the matching id', () {
      final updated = rosterOf(4).withoutPlayer('p1');
      expect(updated.count, 3);
      expect(updated.players.map((p) => p.id), ['p0', 'p2', 'p3']);
    });
  });
}
