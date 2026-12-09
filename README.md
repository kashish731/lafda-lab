# LAFDA LAB (`party_games_app`)

> *Where chaos becomes a core memory.*
>
> All in-app Dart brand references read from `AppConfig.appName` in [`lib/app/app_config.dart`](lib/app/app_config.dart), and the Android/iOS launcher labels live in [`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) and [`ios/Runner/Info.plist`](ios/Runner/Info.plist).

An Android-first (iOS-portable) Flutter party-games app for 3–8 friends in the same physical room. Built offline-first with both **Pass the Phone** (100% offline on one phone) and **Everyone Has a Phone** (local Wi-Fi / Hotspot LAN companion rooms with per-device secret roles & private voting) playable end-to-end today.

## Current Status (Milestone 4 Complete — Persistent Preferences & Cross-Game Night Recap)

- **Visual Identity & Design System (`LAFDA LAB`):**
  - Centralised product branding in `AppConfig` (`LAFDA LAB` — *"Where chaos becomes a core memory."*), Android/iOS launcher labels, custom-painted chemistry-flask `PartyBrandMark`, semantic colour roles (`AppColors`), centralised `AppMotion` durations/curves with reduced-motion support, and unified `AppLoadingState` / `AppErrorState` / `AppEmptyState`.
  - **Redesigned Home Screen:** Original animated hero illustration, `"Who's ready to cause a little chaos?"` headline, prominent `START A PARTY` CTA, interactive **Explore Moods** (*Unhinged*, *Roast Mode*, *Brain Games*, *Spill the Tea*) that filter the lineup live and pre-configure party vibes, and game preview bottom sheets.
  - **Upgraded Party Setup & Lobby:** 3–8 player roster with 8 curated colour+icon avatars, inline nickname/avatar editing, automatic & transferable **Host** badge, active play mode indicator, and energetic lobby with Dare Category / Party Mood selection.
  - **Unified Sound, Haptics & Lifecycle:** Centralised `AppFeedbackController` with bundled WAV sound effects (`assets/sounds/`), live Settings toggles, automatic audio stop on app backgrounding (`WidgetsBindingObserver`), and session-wide cached JSON deck loading (`GameDeckRepository.shared`).
  - **Consistent Game Conclusions:** All three games share `GameRecapActions` (`Play again` / `Play another round`, `Back to lobby`, confirmed `End party`), while keeping each game's unique recap data and personality distinct.
- **Three Complete Offline Pass-the-Phone Games:**
  1. **Dare Roulette (Spin the Bottle + Mystery Cards — Batch 1 Enhanced):** Circular player ring with a custom-painted bottle at the centre, predetermined fair random selection before animation, exact angle calculation with multi-turn natural deceleration stopping precisely on the chosen player, `"THE BOTTLE HAS CHOSEN..."` reveal, **3 unique face-down Mystery Dare Cards** (`"PICK YOUR FATE."`) with 3D flip reveal and session-level repeat avoidance, `"YOUR FATE HAS BEEN SEALED."` presentation with intensity-tagged categories (*Chill*, *Funny*, *Cheeky*, *Chaotic* — 48 dares), `ACCEPT` (with an optional countdown timer shown only on timed dares), `REROLL` (once per turn, same player), `SKIP` (with zero-pressure confirmation), post-dare **Group Reactions** (😂 `LEGENDARY`, 🔥 `ICONIC`, 😭 `CHAOTIC`), continuous round tracking, and Recap.
  2. **Who's That? (Batch 2 Enhanced):** Editorial `"WHO'S MOST LIKELY TO..."` question presentation with distinct *Chill / Cheeky / Chaotic* category badges and unlimited skips, anonymous voting progress (`X OF N VOTES LOCKED`), private pass-the-phone curtains, dramatic `"THE GROUP HAS SPOKEN..."` → `"IT'S [NAME]!"` reveal (with unanimous & tie badges and aggregated-only tallies), optional 15-second **Defend Yourself** stage (zero mic/camera), optional one-tap **Group Reactions** (😂 `THAT'S SO TRUE`, 😭 `ABSOLUTELY NOT`, 🔥 `ICONIC`, 👀 `WE KNEW IT`), and a data-backed 5-round summary with playful awards and round highlights.
  3. **The Impostor (Batch 3 Enhanced):** Secret-file private role reveals (`"YOU'RE IN THE CLEAR."` with `⚡ secretWord` vs. `"YOU'RE THE IMPOSTOR."` with category & contextual hint only), clockwise turn-by-turn clue tracker (`recommendedClueLaps`: 2 laps for 3–4 players, 1 lap for 5–8 players) with optional clue notes & clue history, dedicated `"THE CLUES ARE IN."` discussion countdown & optional verbal interrogation prompts, private suspect voting (no self-votes, duplicate-vote guard, anonymous `X OF N VOTES LOCKED` progress), 2-beat dramatic accusation reveal (`"THE GROUP HAS MADE ITS DECISION."` → `"Unmask The Impostor"`), `"CAUGHT IN 4K."` 6-word last-chance guess, and a mystery recap with strictly data-backed awards (`Master Manipulator`, `Smoothest Bluff`, `Best Poker Face`, `Eagle-Eyed Crew`, `Most Suspicious Clue`).
- **Companion-Phone Mode ("Everyone Has a Phone" — Milestone 3 Complete):**
  - Pure-Dart host-authoritative LAN WebSocket server (`LanCompanionServer`) + client (`LanCompanionClient`) + zero-typing local Wi-Fi UDP room discovery (`LanRoomDiscovery`) with manual 4-digit Room Code + Host IP fallback.
  - Supports **all 3 games** (*Who's That?*, *Dare Roulette*, *The Impostor*) with live presence, token-based reconnection, host kick/close controls, 2-hour idle room expiry, and **strict wire-level per-client privacy projection** (no phone ever receives another player's secret vote or an unpermitted secret word/impostor identity).
- **Persistent Preferences & Cross-Game Night Recap (Milestone 4 Complete):**
  - Local-only persistence via `shared_preferences` (`SharedPreferencesRepository`) automatically remembers Sound, Haptics, default Party Mood, Dare Category, and recent Night Recap highlights across cold restarts with zero cloud upload.
  - Cross-game **Night Recap** screen (`/recap`, accessible from Home and Settings) aggregates real completed sessions from *Who's That?*, *Dare Roulette*, and *The Impostor* with explicit user-initiated `"COPY NIGHT RECAP"` clipboard export and confirmed local clear.
- **Not yet implemented:** Final production application ID, custom adaptive launcher icon PNGs, release signing keystore, and optional cloud/Firebase relay transport (Milestone 5).

## Prerequisites

- **Flutter SDK:** 3.50.2 (`stable` channel, installed at `D:\dev\flutter` and on `PATH`) / **Dart SDK:** 3.14.2
- **Git:** 2.54.0+
- **Android Studio** with Android SDK API 36, build-tools 35/36, `platform-tools`, `cmdline-tools`, and NDK `28.2.13676358`
- An Android emulator (e.g. `Pixel_9_Pro` AVD) or a physical Android device with USB debugging enabled

## Setup & Common Commands

```bash
flutter doctor -v
flutter pub get
dart format .
flutter analyze
flutter test
flutter run
```

Build a debug APK:

```bash
flutter build apk --debug
```

## Dependencies & Rationale

| Package | Section | Why it is included |
|---|---|---|
| `flutter` | `dependencies` | Core Flutter framework, animations, haptics, and offline asset loading. |
| `material_ui` | `dependencies` | Material Design widgets (separated from `package:flutter/material.dart` in Flutter 3.47+). |
| `go_router` | `dependencies` | Declarative routing with custom transitions and roster route guards. |
| `audioplayers` | `dependencies` | Low-latency playback for subtle bundled WAV sound effects (`spin_tick`, `button_tap`, `select_pop`, `reveal_chime`), controllable in Settings. |
| `shared_preferences` | `dependencies` | Local-only on-device persistence for Sound/Haptics toggles, default vibe, and Night Recap history across app restarts. |
| `flutter_test` | `dev_dependencies` | Unit and widget testing framework. |
| `flutter_lints` | `dev_dependencies` | Baseline Dart/Flutter static analysis ruleset. |

## Privacy & Safety Baseline

- Offline-first local play; no accounts, login, ads, or analytics.
- Nicknames only; no real names, contacts, location, camera, microphone, or photo-library permissions.
- Individual votes remain secret, every prompt/dare has a skip path, and nothing is uploaded or shared automatically.
