# Implementation Plan

This plan translates [`PROJECT_BRIEF.md`](PROJECT_BRIEF.md) into incremental milestones. Each milestone has explicit scope boundaries and completion criteria.

## Milestone 0 — Environment & Project Foundation (Completed)

- Toolchain & environment audit (`docs/ENVIRONMENT_AUDIT.md`), neutral Flutter project (`party_games_app`), centralised `AppConfig`, theme tokens, minimal dependencies, and verified `flutter build apk --debug`.

## Milestone 1 — UI Foundation Completion (Completed)

- Shared in-memory `PartySession` / `PartySessionScope`, 3–8 nickname validation, Party Lobby, Game Instructions screen, and shared gameplay shell widgets.

## Milestone 2 — Local Game Engine & Three MVP Games (Completed)

- Pure-Dart state machines (`DeckQueue`, `WhosThatEngine`, `DareRouletteEngine`, `ImpostorEngine`), bundled offline JSON decks under `assets/games/`, and full Pass-the-Phone gameplay for *Who's That?*, *Dare Roulette*, and *The Impostor*.

## Milestone 2.5 — UI/UX Polish & Spin-the-Bottle Dare Roulette Upgrade (Completed)

- **Scope delivered:**
  - Refined design system (`AppColors`, `AppTextStyles`, `AppTheme`, `AmbientBackdrop`, `PartyBrandMark`, `GameEmblem`, `PlayerAvatar`, `TactilePress`) and smooth screen transitions.
  - Redesigned Home landing screen with custom vector hero artwork, `START A PARTY` CTA, interactive **Explore Moods** (*Unhinged*, *Roast Mode*, *Brain Games*, *Spill the Tea*), and game preview bottom sheets.
  - Upgraded Party Setup & Lobby with 8 curated avatars, edit-player bottom sheet, Host badge & host transfer, and 4-category Dare selector.
  - Upgraded **Dare Roulette** into a full circular **Spin the Bottle** experience (`BottleSpinMath`, custom `PartyBottlePainter`, `BottleSpinnerArena` with natural deceleration stopping accurately on the predetermined random player, dramatic player reveal, `ACCEPT` / `REROLL` / `SKIP` actions, 48 dares across *Chill*, *Funny*, *Cheeky*, *Chaotic*).
  - Live Sound & Haptics feedback controller (`AppFeedbackController` + bundled subtle WAVs in `assets/sounds/`) wired to Settings toggles.
  - Polished *Who's That?* and *The Impostor* screens with avatars, animated tally bars, and distinct role vault cards.

## Batch 1 — Dare Roulette Gameplay Experience Enhancement (Completed)

- **Scope delivered:**
  - Extended `DareRouletteEngine` with the full 10-step round lifecycle (`readyToSpin` → `spinning` → `playerRevealed` → `choosingMysteryCard` → `dareRevealed` → `challengeInProgress` → `groupReaction` → `roundComplete` → `readyToSpin` / `gameOver`).
  - Pre-selected **3 unique Mystery Dare Cards** (`MysteryCardPicker`) per turn with session-level repeat avoidance (`usedDareIds`), insufficient-deck safety, 3D flip animation, and lockout of unpicked cards.
  - Upgraded **Dare Categories** (`Chill`, `Funny`, `Cheeky`, `Chaotic`) with 1–4 intensity indicators and concise descriptions.
  - Dedicated `DareRevealView` (`"YOUR FATE HAS BEEN SEALED."`), `DareChallengeView` (showing a live countdown timer ONLY for dares tagged with `durationSeconds` in `assets/games/dare_roulette.json`), skip confirmation dialog, and `GroupReactionView` (😂 `LEGENDARY`, 🔥 `ICONIC`, 😭 `CHAOTIC`).
  - Expanded unit, widget, and small-screen (`360×640`) regression test coverage.

## Batch 2 — Who's That? Gameplay Experience Enhancement (Completed)

- **Scope delivered:**
  - Extended `WhosThatEngine` with locked-vote tracking (`lockedVoteCount`, `allVotesLocked`, duplicate-voter rejection), unanimous sweep detection, optional `defense` phase, optional single-tap `WhosThatReaction` per round, and strictly data-backed `WhosThatGameSummary` awards (`Main Character`, `Most Exposed`, `Certified Innocent`, `Walking Plot Twist`).
  - Modular UI widgets under `lib/features/gameplay/whos_that/widgets/`: `QuestionPresentationCard`, `VotingProgressBanner`, `VotingRevealView`, `PlayerDefenseView` (15-second visual timer, zero mic/camera), and `WhosThatSummaryView`.
  - Targeted content polish in `assets/games/whos_that.json` (removed repeated "Tuesday" phrasing between `wt_chaotic_01` and `wt_chaotic_02`).
  - Added unit, widget, privacy-concealment, and `360×640` small-screen tests without modifying Dare Roulette or The Impostor.

## Batch 3 — The Impostor Gameplay Experience Enhancement (Completed)

- **Scope delivered:**
  - Updated centralised branding in `AppConfig` to **LAFDA LAB** (*Where chaos becomes a core memory.*).
  - Extended `ImpostorEngine` with clockwise turn-by-turn clue tracking (`clueSpeakerOrder`, `recordClueTurn`, `completedClueTurns`, 2-lap tuning for 3–4 players / 1-lap for 5–8 players), dedicated `discussion` phase, duplicate-vote & locked-ballot tracking (`lockedVoteCount`, `allVotesLocked`), 2-beat accusation reveal (`revealAccusation` → `proceedFromAccusation`, preserving `revealVoteOutcome` compatibility), strict 6-word guess validation, and strictly data-backed `ImpostorRoundRecord` / `ImpostorAward` recap generation.
  - Added modular UI widgets under `lib/features/gameplay/impostor/widgets/`: `SecretRoleRevealView`, `ClueRoundView` + `ClueHistoryCard`, `DiscussionView` (visual countdown timer + optional verbal interrogation prompts), `AccusationRevealView`, `FinalGuessView` (`"CAUGHT IN 4K."`), and `ImpostorRecapView`.
  - Validated all 24 word packs in `assets/games/impostor.json` and added unit, widget, privacy-concealment, and `360×640` small-screen regression tests.

## Batch 4 — Cross-Game Polish, Integration & Product Quality (Completed)

- **Scope delivered:**
  - **Finalised LAFDA LAB branding:** Updated native launcher labels (`AndroidManifest.xml`, `Info.plist`) while preserving the neutral package ID, replaced the old crescent mark with LAFDA LAB's custom-painted chemistry flask in `PartyBrandMark`, and removed legacy `"Working title"` / `"AfterHours"` strings from Settings and `pubspec.yaml`.
  - **Design-system & motion consolidation:** Added semantic colour roles to `AppColors`, introduced `AppMotion` (`lib/core/theme/app_motion.dart`) with `effectiveDuration` reduced-motion helpers, and wired `router.dart` and gameplay screens to use shared motion tokens.
  - **Shared UI & deduplication:** Added `AppLoadingState`, `AppErrorState`, `AppEmptyState`, `GameRecapActions` (with confirmed `confirmAndEndParty` dialog across all 3 games), `CountdownTimerCard` (shared by Who's That? defence & The Impostor discussion), and shared `VotingProgressBanner`.
  - **Audio, haptics & lifecycle:** Added injectable dispatch hooks, `playVoteLocked()` / `playGameComplete()`, immediate audio stop on mute, and `WidgetsBindingObserver` background pause handling in `PartyGamesApp`.
  - **Performance & accessibility:** Added `GameDeckRepository.shared` so static JSON decks are read and decoded once per session instead of on every game launch; added `ExcludeSemantics` on decorative `CustomPaint` graphics and semantic labels on live timers and voting banners.
  - **QA & automated tests:** Added `test/batch4_quality_test.dart` covering `AppFeedbackController`, `GameDeckRepository` caching, shared UI states, LAFDA LAB branding/Settings toggles, and an 8-player `360×640` end-to-end QA journey.

## Milestone 3 — Companion-Phone Play ("Everyone Has a Phone") (Completed)

- **Scope delivered:**
  - Enabled `PlayMode.everyoneHasAPhone` in Party Setup with dedicated **Host a Private Room** and **Join a Room** flows (`CompanionEntryScreen`) plus a unified live `CompanionLobbyScreen`.
  - Built a transport-agnostic wire protocol (`CompanionProtocol`, `CompanionRoomSnapshot`) and pure-Dart host-authoritative `CompanionGameCoordinator` supporting all three games (*Who's That?*, *Dare Roulette*, *The Impostor*) with strict per-client wire-level privacy projections (`projectForPlayer`).
  - Implemented zero-cloud local Wi-Fi / Hotspot LAN sync (`LanCompanionServer`, `LanCompanionClient`, `LanRoomDiscovery` UDP beacons + manual Room Code/IP fallback, token-based reconnection, host kick/close controls, and 2-hour idle room expiry) using Dart's built-in `dart:io` — zero new pub packages or Firebase credentials required, while keeping the boundary swappable to Firebase later.
  - Added `<uses-permission android:name="android.permission.INTERNET" />` to `AndroidManifest.xml` for release/profile LAN sockets (still zero camera, mic, contacts, or location permissions).
  - Verified with unit privacy tests, real 3-phone WebSocket loopback integration tests, and `360×640` UI tests (`test/companion_milestone3_test.dart`).

## Milestone 4 — Polish, Persistence & Cross-Game Night Recap (Completed)

- **Scope delivered:**
  - Added `shared_preferences` behind a testable `AppPreferencesRepository` (`SharedPreferencesRepository` + `InMemoryPreferencesRepository`) to persist Sound, Haptics, default Party Mood, Dare Category, and local Night Recap history across cold app restarts.
  - Built cross-game **Night Recap** (`GameRecapEntry`, `NightRecapController`, `NightRecapScope`, `NightRecapScreen`) recording real completed sessions across *Who's That?*, *Dare Roulette*, and *The Impostor* with explicit user-initiated `"COPY NIGHT RECAP"` clipboard export, confirmed clear, and entry points on Home & Settings.
  - Fixed narrow-phone (`360×640`) Home header layout using `Expanded` + `FittedBox` so brand + Night Recap badge + Settings buttons never overflow.
  - Verified with persistence, cold-restart, and `360×640` UI tests (`test/milestone4_recap_prefs_test.dart`).

## Milestone 5 — Release Preparation

- **Scope:** Final product name, app icon & brand system, final Android application ID, owner-approved release signing, privacy policy, Play Store internal testing, and iOS portability review.
