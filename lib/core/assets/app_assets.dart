/// Centralised typed registry of offline image and audio assets for LAFDA LAB.
///
/// Keeps every asset path declared in one place so updates, cache precaching,
/// and bundle-integrity tests never drift across screens or widgets.
abstract final class AppAssets {
  // Brand mascot & archived source icon lockup.
  static const String mascotFlask = 'assets/images/mascot_flask.webp';
  static const String legacyLogo = 'assets/images/lafda_lab_logo.png';

  // Full-bleed 16:9 game marquee posters (960x540 WebP).
  static const String posterDareRoulette =
      'assets/images/poster_dare_roulette.webp';
  static const String posterWhosThat = 'assets/images/poster_whos_that.webp';
  static const String posterImpostor = 'assets/images/poster_impostor.webp';

  // Atmospheric 9:16 neon stage backgrounds (720x1280 WebP).
  static const String bgHub = 'assets/images/backgrounds/bg_hub.webp';
  static const String bgDarePit = 'assets/images/backgrounds/bg_dare_pit.webp';
  static const String bgStudioShow =
      'assets/images/backgrounds/bg_studio_show.webp';
  static const String bgImpostorLab =
      'assets/images/backgrounds/bg_impostor_lab.webp';

  // Transparent die-cut comic-arcade mood illustrations (320x320 RGBA WebP).
  static const String moodUnhinged = 'assets/images/moods/mood_unhinged.webp';
  static const String moodRoastMode =
      'assets/images/moods/mood_roast_mode.webp';
  static const String moodBrainGames =
      'assets/images/moods/mood_brain_games.webp';
  static const String moodSpillTheTea =
      'assets/images/moods/mood_spill_the_tea.webp';

  // Illustrated circular neon mascot player avatars (256x256 RGBA WebP).
  // Aligned 1:1 with `playerAvatarNames` and `AppColors.avatarPalette`.
  static const List<String> playerAvatars = [
    'assets/images/avatars/avatar_0_spark.webp',
    'assets/images/avatars/avatar_1_flame.webp',
    'assets/images/avatars/avatar_2_star.webp',
    'assets/images/avatars/avatar_3_night_owl.webp',
    'assets/images/avatars/avatar_4_dj.webp',
    'assets/images/avatars/avatar_5_wildcard.webp',
    'assets/images/avatars/avatar_6_lucky.webp',
    'assets/images/avatars/avatar_7_chaos.webp',
  ];

  /// Returns the deterministic avatar badge asset path for [avatarIndex].
  static String playerAvatar(int avatarIndex) =>
      playerAvatars[avatarIndex.abs() % playerAvatars.length];

  /// Active runtime image assets bundled inside `assets/images/`.
  static const List<String> allRuntimeImages = [
    mascotFlask,
    posterDareRoulette,
    posterWhosThat,
    posterImpostor,
    bgHub,
    bgDarePit,
    bgStudioShow,
    bgImpostorLab,
    moodUnhinged,
    moodRoastMode,
    moodBrainGames,
    moodSpillTheTea,
    ...playerAvatars,
  ];

  // Offline low-latency sound-effect paths (relative to `assets/` for AudioPlayer).
  static const String soundButtonTap = 'sounds/button_tap.wav';
  static const String soundSelectPop = 'sounds/select_pop.wav';
  static const String soundVoteLock = 'sounds/vote_lock.wav';
  static const String soundCardFlip = 'sounds/card_flip.wav';
  static const String soundTimerBuzzer = 'sounds/timer_buzzer.wav';
  static const String soundSpinTick = 'sounds/spin_tick.wav';
  static const String soundRevealChime = 'sounds/reveal_chime.wav';
  static const String soundFanfareWin = 'sounds/fanfare_win.wav';
}
