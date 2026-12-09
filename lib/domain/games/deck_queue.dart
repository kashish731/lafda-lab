import 'dart:math';

import '../models/party_mood.dart';
import '../models/prompts.dart';

/// Mood-aware shuffled draw queue.
///
/// Draws items matching [preferredMood] first, then falls back to other moods
/// so skips never exhaust a session prematurely. If every item in the deck has
/// been drawn, the deck reshuffles seamlessly.
class DeckQueue<T extends HasMood> {
  DeckQueue({
    required List<T> items,
    required this.preferredMood,
    Random? random,
  }) : _allItems = List.unmodifiable(items),
       _random = random ?? Random() {
    if (_allItems.isEmpty) {
      throw ArgumentError('DeckQueue requires at least one item.');
    }
    _refill();
  }

  final List<T> _allItems;
  final PartyMood preferredMood;
  final Random _random;
  final List<T> _queue = [];
  String? _lastDrawnId;

  T next() {
    if (_queue.isEmpty) {
      _refill();
    }
    final item = _queue.removeAt(0);
    _lastDrawnId = item.id;
    return item;
  }

  void _refill() {
    final matching =
        _allItems.where((item) => item.mood == preferredMood).toList()
          ..shuffle(_random);
    final fallback =
        _allItems.where((item) => item.mood != preferredMood).toList()
          ..shuffle(_random);

    _queue
      ..clear()
      ..addAll(matching)
      ..addAll(fallback);

    // Avoid repeating the exact same item back-to-back across a reshuffle.
    if (_queue.length > 1 && _queue.first.id == _lastDrawnId) {
      final first = _queue.removeAt(0);
      _queue.add(first);
    }
  }
}
