import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/local/app_preferences_repository.dart';
import '../domain/models/game_definition.dart';
import '../domain/models/night_recap.dart';

/// Owns the local-only cross-game Night Recap across all three LAFDA LAB games.
///
/// Entries are persisted on-device via [AppPreferencesRepository] (capped at
/// 30 recent games) and can be cleared anytime by the user.
class NightRecapController extends ChangeNotifier {
  NightRecapController({this.preferences});

  static const int maxSavedEntries = 30;

  final AppPreferencesRepository? preferences;
  final List<GameRecapEntry> _entries = [];
  bool _disposed = false;

  /// Completed games, newest first.
  List<GameRecapEntry> get entries => List.unmodifiable(_entries);

  bool get isEmpty => _entries.isEmpty;
  int get totalGamesPlayed => _entries.length;
  int get totalRoundsPlayed =>
      _entries.fold<int>(0, (sum, entry) => sum + entry.roundsPlayed);

  List<String> get distinctPlayers {
    final seen = <String>{};
    final result = <String>[];
    for (final entry in _entries) {
      for (final name in entry.playerNames) {
        if (seen.add(name.toLowerCase())) {
          result.add(name);
        }
      }
    }
    return List.unmodifiable(result);
  }

  int countForGame(GameId gameId) =>
      _entries.where((entry) => entry.gameId == gameId).length;

  /// Loads previously saved local recap entries from on-device storage.
  void hydrateFromJson(String? rawJson) {
    if (_disposed || rawJson == null || rawJson.isEmpty) return;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List<dynamic>) return;
      final loaded = [
        for (final item in decoded)
          if (item is Map<String, dynamic>) GameRecapEntry.fromJson(item),
      ];
      _entries
        ..clear()
        ..addAll(loaded.take(maxSavedEntries));
      notifyListeners();
    } catch (_) {
      // Ignore corrupt local data safely.
    }
  }

  /// Records a completed game/round (deduplicated by [GameRecapEntry.id]).
  void recordEntry(GameRecapEntry entry) {
    if (_disposed) return;
    if (_entries.any((existing) => existing.id == entry.id)) return;
    _entries.insert(0, entry);
    if (_entries.length > maxSavedEntries) {
      _entries.removeRange(maxSavedEntries, _entries.length);
    }
    notifyListeners();
    _persist();
  }

  /// Clears all local Night Recap entries.
  Future<void> clearAll() async {
    if (_disposed) return;
    _entries.clear();
    notifyListeners();
    await preferences?.clearNightRecap();
  }

  String buildShareableSummary() => formatNightRecapText(_entries);

  void _persist() {
    final prefs = preferences;
    if (prefs == null) return;
    final encoded = jsonEncode([for (final e in _entries) e.toJson()]);
    prefs.saveNightRecapJson(encoded);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
