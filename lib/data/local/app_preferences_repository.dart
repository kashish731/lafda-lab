import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/dare_category.dart';
import '../../domain/models/party_mood.dart';

/// Persisted local-only preferences snapshot (never uploaded or synced).
class SavedAppPreferences {
  const SavedAppPreferences({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.defaultMood = PartyMood.chill,
    this.defaultDareCategory = DareCategory.funny,
    this.nightRecapJson,
  });

  final bool soundEnabled;
  final bool hapticsEnabled;
  final PartyMood defaultMood;
  final DareCategory defaultDareCategory;
  final String? nightRecapJson;
}

/// Abstract local preference store so production uses `shared_preferences` and
/// headless tests can inject [InMemoryPreferencesRepository].
abstract class AppPreferencesRepository {
  Future<SavedAppPreferences> load();
  Future<void> setSoundEnabled(bool enabled);
  Future<void> setHapticsEnabled(bool enabled);
  Future<void> setDefaultMood(PartyMood mood);
  Future<void> setDefaultDareCategory(DareCategory category);
  Future<void> saveNightRecapJson(String json);
  Future<void> clearNightRecap();
}

/// On-device persistence backed by `shared_preferences`.
///
/// Fails gracefully if platform channels are unavailable (e.g. headless tests).
class SharedPreferencesRepository implements AppPreferencesRepository {
  SharedPreferencesRepository({Future<SharedPreferences> Function()? provider})
    : _provider = provider ?? SharedPreferences.getInstance;

  static const String keySoundEnabled = 'lafda_sound_enabled';
  static const String keyHapticsEnabled = 'lafda_haptics_enabled';
  static const String keyDefaultMood = 'lafda_default_mood';
  static const String keyDefaultDareCategory = 'lafda_default_dare_category';
  static const String keyNightRecap = 'lafda_night_recap_v1';

  final Future<SharedPreferences> Function() _provider;
  SharedPreferences? _prefs;

  Future<SharedPreferences?> _getPrefs() async {
    if (_prefs != null) return _prefs;
    try {
      return _prefs = await _provider();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<SavedAppPreferences> load() async {
    final prefs = await _getPrefs();
    if (prefs == null) return const SavedAppPreferences();

    final moodRaw = prefs.getString(keyDefaultMood);
    final dareRaw = prefs.getString(keyDefaultDareCategory);

    return SavedAppPreferences(
      soundEnabled: prefs.getBool(keySoundEnabled) ?? true,
      hapticsEnabled: prefs.getBool(keyHapticsEnabled) ?? true,
      defaultMood: PartyMood.values.any((m) => m.name == moodRaw)
          ? PartyMood.values.byName(moodRaw!)
          : PartyMood.chill,
      defaultDareCategory: DareCategory.values.any((c) => c.name == dareRaw)
          ? DareCategory.values.byName(dareRaw!)
          : DareCategory.funny,
      nightRecapJson: prefs.getString(keyNightRecap),
    );
  }

  @override
  Future<void> setSoundEnabled(bool enabled) async {
    final prefs = await _getPrefs();
    await prefs?.setBool(keySoundEnabled, enabled);
  }

  @override
  Future<void> setHapticsEnabled(bool enabled) async {
    final prefs = await _getPrefs();
    await prefs?.setBool(keyHapticsEnabled, enabled);
  }

  @override
  Future<void> setDefaultMood(PartyMood mood) async {
    final prefs = await _getPrefs();
    await prefs?.setString(keyDefaultMood, mood.name);
  }

  @override
  Future<void> setDefaultDareCategory(DareCategory category) async {
    final prefs = await _getPrefs();
    await prefs?.setString(keyDefaultDareCategory, category.name);
  }

  @override
  Future<void> saveNightRecapJson(String json) async {
    final prefs = await _getPrefs();
    await prefs?.setString(keyNightRecap, json);
  }

  @override
  Future<void> clearNightRecap() async {
    final prefs = await _getPrefs();
    await prefs?.remove(keyNightRecap);
  }
}

/// Pure in-memory store for deterministic unit and widget tests.
class InMemoryPreferencesRepository implements AppPreferencesRepository {
  InMemoryPreferencesRepository([this._current = const SavedAppPreferences()]);

  SavedAppPreferences _current;

  SavedAppPreferences get current => _current;

  @override
  Future<SavedAppPreferences> load() async => _current;

  @override
  Future<void> setSoundEnabled(bool enabled) async {
    _current = SavedAppPreferences(
      soundEnabled: enabled,
      hapticsEnabled: _current.hapticsEnabled,
      defaultMood: _current.defaultMood,
      defaultDareCategory: _current.defaultDareCategory,
      nightRecapJson: _current.nightRecapJson,
    );
  }

  @override
  Future<void> setHapticsEnabled(bool enabled) async {
    _current = SavedAppPreferences(
      soundEnabled: _current.soundEnabled,
      hapticsEnabled: enabled,
      defaultMood: _current.defaultMood,
      defaultDareCategory: _current.defaultDareCategory,
      nightRecapJson: _current.nightRecapJson,
    );
  }

  @override
  Future<void> setDefaultMood(PartyMood mood) async {
    _current = SavedAppPreferences(
      soundEnabled: _current.soundEnabled,
      hapticsEnabled: _current.hapticsEnabled,
      defaultMood: mood,
      defaultDareCategory: _current.defaultDareCategory,
      nightRecapJson: _current.nightRecapJson,
    );
  }

  @override
  Future<void> setDefaultDareCategory(DareCategory category) async {
    _current = SavedAppPreferences(
      soundEnabled: _current.soundEnabled,
      hapticsEnabled: _current.hapticsEnabled,
      defaultMood: _current.defaultMood,
      defaultDareCategory: category,
      nightRecapJson: _current.nightRecapJson,
    );
  }

  @override
  Future<void> saveNightRecapJson(String json) async {
    _current = SavedAppPreferences(
      soundEnabled: _current.soundEnabled,
      hapticsEnabled: _current.hapticsEnabled,
      defaultMood: _current.defaultMood,
      defaultDareCategory: _current.defaultDareCategory,
      nightRecapJson: json,
    );
  }

  @override
  Future<void> clearNightRecap() async {
    _current = SavedAppPreferences(
      soundEnabled: _current.soundEnabled,
      hapticsEnabled: _current.hapticsEnabled,
      defaultMood: _current.defaultMood,
      defaultDareCategory: _current.defaultDareCategory,
    );
  }
}
