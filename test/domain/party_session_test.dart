import 'package:flutter_test/flutter_test.dart';
import 'package:party_games_app/app/party_session_controller.dart';
import 'package:party_games_app/data/local/game_catalog.dart';
import 'package:party_games_app/domain/models/dare_category.dart';
import 'package:party_games_app/domain/models/game_definition.dart';
import 'package:party_games_app/domain/models/party_mood.dart';
import 'package:party_games_app/domain/models/play_mode.dart';
import 'package:party_games_app/domain/models/player_roster.dart';

void main() {
  group('PartySessionController', () {
    test('cannot enter lobby until at least 3 players are added', () {
      final controller = PartySessionController();
      expect(controller.session.canEnterLobby, isFalse);

      controller.addPlayer('Sam');
      controller.addPlayer('Priya');
      expect(controller.session.canEnterLobby, isFalse);

      controller.addPlayer('Jo');
      expect(controller.session.canEnterLobby, isTrue);
    });

    test('assigns first player as host and transfers host when removed', () {
      final controller = PartySessionController();
      controller.addPlayer('Sam');
      controller.addPlayer('Priya');
      controller.addPlayer('Jo');

      final sam = controller.roster.players[0];
      final priya = controller.roster.players[1];
      expect(controller.session.isHost(sam.id), isTrue);

      controller.setHost(priya.id);
      expect(controller.session.isHost(priya.id), isTrue);

      controller.removePlayer(priya.id);
      expect(controller.session.isHost(sam.id), isTrue);
    });

    test('edits player nickname and avatar while enforcing uniqueness', () {
      final controller = PartySessionController();
      controller.addPlayer('Sam', avatarIndex: 0);
      controller.addPlayer('Priya', avatarIndex: 1);

      final sam = controller.roster.players.first;
      // Keeping same name with new avatar succeeds.
      expect(
        controller.updatePlayer(
          playerId: sam.id,
          rawNickname: 'Sam',
          avatarIndex: 5,
        ),
        isNull,
      );
      expect(controller.roster.players.first.avatarIndex, 5);

      // Renaming to another player's nickname fails.
      expect(
        controller.updatePlayer(playerId: sam.id, rawNickname: 'priya'),
        NicknameIssue.duplicate,
      );

      // Valid rename succeeds.
      expect(
        controller.updatePlayer(playerId: sam.id, rawNickname: 'Sammy'),
        isNull,
      );
      expect(controller.roster.players.first.nickname, 'Sammy');
    });

    test('switches between Pass the Phone and Everyone Has a Phone modes', () {
      final controller = PartySessionController();
      expect(controller.playMode, PlayMode.passThePhone);

      controller.selectPlayMode(PlayMode.everyoneHasAPhone);
      expect(controller.playMode, PlayMode.everyoneHasAPhone);

      controller.selectPlayMode(PlayMode.passThePhone);
      expect(controller.playMode, PlayMode.passThePhone);
    });

    test('updates selected game, mood, dare category, and resets cleanly', () {
      final controller = PartySessionController();
      controller.addPlayer('Sam');
      controller.selectGame(GameId.impostor);
      controller.selectMood(PartyMood.chaotic);
      controller.selectDareCategory(DareCategory.funny);

      expect(controller.selectedGameId, GameId.impostor);
      expect(controller.mood, PartyMood.chaotic);
      expect(controller.dareCategory, DareCategory.funny);

      controller.resetSession();
      expect(controller.roster.isEmpty, isTrue);
      expect(controller.selectedGameId, GameId.whosThat);
      expect(controller.mood, PartyMood.chill);
      expect(controller.dareCategory, DareCategory.funny);
    });
  });

  test('gameById resolves every GameId in the catalogue', () {
    for (final id in GameId.values) {
      expect(gameById(id).id, id);
    }
  });
}
