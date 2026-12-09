import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/models/prompts.dart';

/// Loads bundled, offline JSON game decks from `assets/games/`.
///
/// Use [shared] in production screens so each static JSON deck is read and
/// decoded at most once per app session rather than on every route transition.
class GameDeckRepository {
  GameDeckRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  /// Shared session-wide cache instance used by default across all three games.
  static final GameDeckRepository shared = GameDeckRepository();

  static const String whosThatAsset = 'assets/games/whos_that.json';
  static const String dareRouletteAsset = 'assets/games/dare_roulette.json';
  static const String impostorAsset = 'assets/games/impostor.json';

  final AssetBundle _bundle;

  List<WhosThatPrompt>? _whosThatCache;
  List<DarePrompt>? _dareCache;
  List<ImpostorPack>? _impostorCache;

  Future<List<WhosThatPrompt>> loadWhosThatPrompts() async {
    if (_whosThatCache != null) return _whosThatCache!;
    final raw = await _bundle.loadString(whosThatAsset);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = (decoded['prompts'] as List<dynamic>)
        .map((e) => WhosThatPrompt.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return _whosThatCache = list;
  }

  Future<List<DarePrompt>> loadDarePrompts() async {
    if (_dareCache != null) return _dareCache!;
    final raw = await _bundle.loadString(dareRouletteAsset);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = (decoded['dares'] as List<dynamic>)
        .map((e) => DarePrompt.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return _dareCache = list;
  }

  Future<List<ImpostorPack>> loadImpostorPacks() async {
    if (_impostorCache != null) return _impostorCache!;
    final raw = await _bundle.loadString(impostorAsset);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = (decoded['packs'] as List<dynamic>)
        .map((e) => ImpostorPack.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return _impostorCache = list;
  }
}
