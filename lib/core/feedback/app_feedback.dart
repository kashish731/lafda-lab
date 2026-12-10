import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/local/app_preferences_repository.dart';
import '../assets/app_assets.dart';

enum FeedbackHapticKind { lightImpact, selectionClick, mediumImpact }

typedef SoundDispatchCallback = void Function(String assetPath, double volume);
typedef HapticDispatchCallback = void Function(FeedbackHapticKind kind);

/// Centralised optional sound & haptic feedback controller for LAFDA LAB.
///
/// Audio playback uses low-latency bundled WAV playback via [AudioPlayer] and
/// fails silently in headless/test environments without native audio bindings.
/// Supports injectable dispatch callbacks so audio/haptic toggling and
/// throttling can be verified directly in unit tests.
class AppFeedbackController extends ChangeNotifier {
  AppFeedbackController({
    this.enablePlatformAudio = true,
    this.onSoundPlayed,
    this.onHapticTriggered,
    this.preferences,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final bool enablePlatformAudio;
  final SoundDispatchCallback? onSoundPlayed;
  final HapticDispatchCallback? onHapticTriggered;
  final AppPreferencesRepository? preferences;
  final DateTime Function() _clock;

  bool _soundEnabled = true;
  bool _hapticsEnabled = true;
  bool _disposed = false;

  AudioPlayer? _tickPlayer;
  AudioPlayer? _effectPlayer;
  DateTime _lastTickAt = DateTime.fromMillisecondsSinceEpoch(0);

  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;

  /// Applies persisted preferences silently on startup without firing sounds.
  void hydrate({required bool soundEnabled, required bool hapticsEnabled}) {
    if (_disposed) return;
    if (_soundEnabled == soundEnabled && _hapticsEnabled == hapticsEnabled) {
      return;
    }
    _soundEnabled = soundEnabled;
    _hapticsEnabled = hapticsEnabled;
    if (!_soundEnabled) stopAll();
    notifyListeners();
  }

  void setSoundEnabled(bool enabled) {
    if (_disposed || _soundEnabled == enabled) return;
    _soundEnabled = enabled;
    if (!enabled) {
      stopAll();
    }
    preferences?.setSoundEnabled(enabled);
    notifyListeners();
    if (enabled) playSelect();
  }

  void setHapticsEnabled(bool enabled) {
    if (_disposed || _hapticsEnabled == enabled) return;
    _hapticsEnabled = enabled;
    preferences?.setHapticsEnabled(enabled);
    notifyListeners();
    if (enabled) _triggerHaptic(FeedbackHapticKind.selectionClick);
  }

  void playButtonTap() {
    if (_disposed) return;
    if (_hapticsEnabled) _triggerHaptic(FeedbackHapticKind.lightImpact);
    if (_soundEnabled) _playAsset(AppAssets.soundButtonTap, volume: 0.45);
  }

  void playSelect() {
    if (_disposed) return;
    if (_hapticsEnabled) _triggerHaptic(FeedbackHapticKind.selectionClick);
    if (_soundEnabled) _playAsset(AppAssets.soundSelectPop, volume: 0.5);
  }

  void playVoteLocked() {
    if (_disposed) return;
    if (_hapticsEnabled) _triggerHaptic(FeedbackHapticKind.lightImpact);
    if (_soundEnabled) _playAsset(AppAssets.soundVoteLock, volume: 0.56);
  }

  void playCardFlip() {
    if (_disposed) return;
    if (_hapticsEnabled) _triggerHaptic(FeedbackHapticKind.selectionClick);
    if (_soundEnabled) _playAsset(AppAssets.soundCardFlip, volume: 0.54);
  }

  void playTimerBuzzer() {
    if (_disposed) return;
    if (_hapticsEnabled) _triggerHaptic(FeedbackHapticKind.mediumImpact);
    if (_soundEnabled) _playAsset(AppAssets.soundTimerBuzzer, volume: 0.62);
  }

  /// Throttled subtle tick fired as the Dare Roulette bottle sweeps across
  /// player sectors.
  void playSpinTick() {
    if (_disposed) return;
    final now = _clock();
    if (now.difference(_lastTickAt).inMilliseconds < 48) return;
    _lastTickAt = now;

    if (_hapticsEnabled) _triggerHaptic(FeedbackHapticKind.selectionClick);
    if (_soundEnabled) _playTickAsset();
  }

  void playReveal() {
    if (_disposed) return;
    if (_hapticsEnabled) _triggerHaptic(FeedbackHapticKind.mediumImpact);
    if (_soundEnabled) _playAsset(AppAssets.soundRevealChime, volume: 0.65);
  }

  void playGameComplete() {
    if (_disposed) return;
    if (_hapticsEnabled) _triggerHaptic(FeedbackHapticKind.mediumImpact);
    if (_soundEnabled) _playAsset(AppAssets.soundFanfareWin, volume: 0.72);
  }

  /// Stops any currently playing audio (called when muted or app is paused).
  void stopAll() {
    if (!enablePlatformAudio) return;
    _tickPlayer?.stop().catchError((_) {});
    _effectPlayer?.stop().catchError((_) {});
  }

  void _triggerHaptic(FeedbackHapticKind kind) {
    if (onHapticTriggered != null) {
      onHapticTriggered!(kind);
      return;
    }
    final Future<void> Function() action = switch (kind) {
      FeedbackHapticKind.lightImpact => HapticFeedback.lightImpact,
      FeedbackHapticKind.selectionClick => HapticFeedback.selectionClick,
      FeedbackHapticKind.mediumImpact => HapticFeedback.mediumImpact,
    };
    action().catchError((_) {});
  }

  void _playTickAsset() {
    if (onSoundPlayed != null) {
      onSoundPlayed!(AppAssets.soundSpinTick, 0.42);
      return;
    }
    if (!enablePlatformAudio) return;
    try {
      final player = _tickPlayer ??= AudioPlayer()
        ..setReleaseMode(ReleaseMode.stop)
        ..setPlayerMode(PlayerMode.lowLatency);
      player
          .play(AssetSource(AppAssets.soundSpinTick), volume: 0.42)
          .catchError((_) {});
    } catch (_) {
      // Ignore audio errors on platforms without audio bindings (e.g. tests).
    }
  }

  void _playAsset(String assetPath, {required double volume}) {
    if (onSoundPlayed != null) {
      onSoundPlayed!(assetPath, volume);
      return;
    }
    if (!enablePlatformAudio) return;
    try {
      final player = _effectPlayer ??= AudioPlayer()
        ..setReleaseMode(ReleaseMode.stop);
      player.play(AssetSource(assetPath), volume: volume).catchError((_) {});
    } catch (_) {
      // Ignore audio errors on platforms without audio bindings (e.g. tests).
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _tickPlayer?.dispose();
    _effectPlayer?.dispose();
    super.dispose();
  }
}
