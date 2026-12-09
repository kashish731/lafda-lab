# LAFDA LAB — Technical & Product Project Summary

> **Tagline:** *Where chaos becomes a core memory.*  
> **Repository / Package:** `party_games_app`  
> **Platform:** Flutter `3.50.2` / Dart `3.14.2` (Android-first, iOS-portable)  
> **Status:** Milestones 0–4 & Quality Batches 1–4 Complete · MVP Closed-Testing Ready  
> **Last Verified:** `flutter analyze` (0 issues) · **63 / 63** automated tests passing · `app-debug.apk` built cleanly

---

## 1. Executive Summary

**LAFDA LAB** is an offline-first, same-room mobile party-game application designed for groups of **3–8 adults** playing together in the same physical space. It pairs a cohesive dark-first visual identity and tactile motion system with **two full play modes**:

1. **Pass the Phone (100% Offline):** A single device shared around the table with privacy curtains protecting secret roles and votes between turns.
2. **Everyone Has a Phone (Local Wi-Fi / Hotspot LAN):** Each player joins a private room on their own phone via auto-discovery or a 4-digit room code + host IP, powered by a pure-Dart host-authoritative WebSocket server with zero cloud setup or recurring backend cost.

Three complete, distinct games are playable end-to-end in both modes—**Who's That?**, **Dare Roulette**, and **The Impostor**—backed by curated, policy-checked JSON decks, persistent local preferences, and a cross-game **Night Recap**.

---

## 2. Architecture Overview

The codebase follows a **feature-first architecture** with strict separation between presentation widgets, pure-Dart game rules, and local/LAN data services:

```mermaid
flowchart LR
    UI["Presentation Layer\nlib/features/*"] --> State["App Scopes & Controllers\nPartySession · CompanionSession\nNightRecap · AppFeedback"]
    State --> Domain["Pure-Dart Domain Layer\nWhosThatEngine · DareRouletteEngine\nImpostorEngine · CompanionGameCoordinator"]
    State --> Data["Local & LAN Data Layer\nGameDeckRepository (cached)\nAppPreferencesRepository\nLanCompanionServer / Client / Discovery"]
    Data --> Assets["Offline Assets\nassets/games/*.json\nassets/sounds/*.wav\nassets/images/lafda_lab_logo.png"]
```

### Key Architectural Principles
- **Zero game rules inside UI widgets:** Every game engine (`WhosThatEngine`, `DareRouletteEngine`, `ImpostorEngine`, and `CompanionGameCoordinator`) is pure Dart with injectable `Random`, enabling deterministic unit tests and strict phase-transition guards.
- **Offline-first & transport-agnostic:** Pass-the-Phone mode never touches networking. Companion-Phone mode sits behind a typed JSON protocol (`CompanionProtocol`) and `CompanionRoomSnapshot`, allowing the current zero-cloud LAN WebSocket transport to be swapped for Firebase Realtime Database later without rewriting gameplay UI.
- **Session-wide JSON caching:** `GameDeckRepository.shared` reads and decodes each bundled JSON deck (`whos_that.json`, `dare_roulette.json`, `impostor.json`) once per app session rather than re-reading disk on every screen launch.
- **Minimal dependencies:** Only 4 runtime dependencies beyond Flutter SDK: `material_ui`, `go_router`, `audioplayers`, and `shared_preferences`.

---

## 3. Product & Gameplay Capabilities

### 3.1 Home, Setup, Lobby & Navigation
- **Landing / Home (`lib/features/home/`):** LAFDA LAB chemistry-flask brand mark, animated custom-painted tabletop hero illustration, primary `START A PARTY` CTA, interactive **Explore Moods** (*Unhinged*, *Roast Mode*, *Brain Games*, *Spill the Tea*) that filter the game lineup live and pre-configure party vibes, game preview bottom sheets, **Night Recap** badge button, and **Settings**.
- **Party Setup (`lib/features/party_setup/`):** Mode selector (**Pass the Phone** vs. **Everyone Has a Phone**), 3–8 player nickname validation (uniqueness, length limits, empty guards), 8 colour+icon avatars, inline player editing, and automatic/transferable **Host** assignment.
- **Party Lobby & Instructions (`lib/features/lobby/`):** Active crew summary, game picker, mood/dare-category selector, concise pre-game rules, and `go_router` route guards preventing navigation into Lobby or Gameplay with fewer than 3 players.
- **Gameplay Scaffold (`lib/features/gameplay/shared/gameplay_scaffold.dart`):** Shared ambient backdrop, accidental-back exit confirmation dialog preserving the party roster, and unified `GameRecapActions` (`Play again`, `Back to lobby`, confirmed `End party`).

### 3.2 Game 1 — Who's That?
- **Content:** 36 curated prompts across *Chill*, *Cheeky*, and *Chaotic* vibes (`assets/games/whos_that.json`), with unlimited prompt skipping that never increments the round counter.
- **Lifecycle:** `promptPreview` → `handoff` / `voting` (or simultaneous per-phone voting in Companion mode) → `readyToReveal` → `roundReveal` → optional `defense` → next round (5 rounds) → `gameOver`.
- **Signature Interactions:**
  - Anonymous `"X OF N VOTES LOCKED"` progress banner concealing partial totals and individual ballots.
  - Dramatic `"THE GROUP HAS SPOKEN..."` → `"IT'S [NAME]!"` / `"IT'S A TIE: ..."` reveal with `UNANIMOUS` badge and aggregated-only vote bars.
  - Optional 15-second **Defend Yourself** visual countdown timer (zero microphone/camera usage).
  - Lightweight optional **Group Reactions** (`😂 THAT'S SO TRUE`, `😭 ABSOLUTELY NOT`, `🔥 ICONIC`, `👀 WE KNEW IT`).
  - Strictly data-derived 5-round awards (`Main Character`, `Most Exposed`, `Certified Innocent`, `Walking Plot Twist`).

### 3.3 Game 2 — Dare Roulette
- **Content:** 48 boundary-checked dares across 4 intensity-tagged categories (*Chill*, *Funny*, *Cheeky*, *Chaotic*) in `assets/games/dare_roulette.json`, with optional `durationSeconds` metadata on timed challenges.
- **Lifecycle:** `readyToSpin` → `spinning` → `playerRevealed` → `choosingMysteryCard` → `dareRevealed` → `challengeInProgress` → `groupReaction` → `roundComplete` → next round / `gameOver`.
- **Signature Interactions:**
  - **Spin the Bottle Arena:** Circular player ring (`BottleSpinnerArena`) with custom-painted bottle (`PartyBottlePainter`). Target player is selected **before** animation starts (`BottleSpinMath`), guaranteeing exact visual-to-logic alignment with natural multi-turn deceleration and throttled sector tick feedback.
  - **3 Mystery Dare Cards:** Pre-selected unique dares per turn with session-level repeat avoidance (`usedDareIds`), 3D card flip reveal, and lockout of unpicked cards.
  - **Challenge Controls:** `ACCEPT` (with live countdown timer only when supported by dare metadata), `REROLL` (strictly once per turn, preserving the chosen player), `SKIP` (with zero-shame confirmation), and **Crowd Verdict** reactions (`😂 LEGENDARY`, `🔥 ICONIC`, `😭 CHAOTIC`).

### 3.4 Game 3 — The Impostor
- **Content:** 24 curated word packs (`assets/games/impostor.json`), each with a unique secret word, category, contextual impostor hint, and 5 unique decoy words.
- **Lifecycle:** `roleHandoff` / `roleReveal` → `clueDiscussion` (clockwise turn-by-turn across 2 laps for 3–4 players or 1 lap for 5–8 players) → `discussion` → `voteHandoff` / `voting` → `readyToReveal` → `accusationReveal` (Beat 1) → `impostorGuess` (Beat 2 if caught) → `roundResult`.
- **Signature Interactions:**
  - Secret-file private role cards: `"YOU'RE IN THE CLEAR."` + `"⚡ [Secret Word]"` for crewmates vs. `"YOU'RE THE IMPOSTOR."` + contextual hint only for the impostor.
  - Animated `"SPEAKING NOW"` spotlight, optional clue notes, Clue History card, and `"THE CLUES ARE IN."` discussion countdown + optional tap-to-interrogate verbal prompts.
  - Private suspect voting with **no self-voting** enforced in both UI and engine.
  - **2-Beat Accusation Reveal** (`"THE GROUP HAS MADE ITS DECISION."` → `"Unmask The Impostor"`) followed by `"CAUGHT IN 4K."` **6-word last-chance guess** (1 pick from secret word + 5 decoys) if caught by strict plurality, or tie/misdirected escape.
  - Mystery Recap with strictly data-backed awards (`Master Manipulator`, `Smoothest Bluff`, `Best Poker Face`, `Eagle-Eyed Crew`, `Most Suspicious Clue`).

### 3.5 Companion-Phone Mode ("Everyone Has a Phone")
- **Host-Authoritative LAN Architecture:** `LanCompanionServer` binds a pure `dart:io` HTTP/WebSocket server on the host phone (`port 4242` with ephemeral fallback), generates a 4-digit room code, tracks online/reconnecting presence, supports token-based reconnection, host kick/close, and 2-hour idle room expiry.
- **Zero-Typing Local Discovery:** Optional UDP broadcast beacons (`LanRoomDiscovery` on port `4243`) surface nearby rooms on the same Wi-Fi automatically, alongside manual 4-digit Room Code + Host IP entry for restricted hotspots.
- **Wire-Level Privacy Projection:** On every state mutation, the server computes `projectForPlayer(viewerPlayerId)` per WebSocket. In *The Impostor*, the impostor's socket payload **never** contains `secretWord` prior to `roundResult`; in *Who's That?*, individual voter-to-candidate mappings are **never** stored or transmitted.

### 3.6 Persistent Local Preferences & Cross-Game Night Recap
- **Persistence (`shared_preferences`):** `AppPreferencesRepository` silently hydrates Sound, Haptics, default Party Mood, default Dare Category, and saved Night Recap history across cold restarts.
- **Night Recap (`/recap`):** Automatically records real completed sessions across all 3 games, displays totals, crew list, per-game counts, and awards, and offers explicit user-initiated **Copy Night Recap** (`Clipboard.setData`) and confirmed **Clear Night Recap**.

---

## 4. Brand & Design System

| Token | Hex | Role |
|---|---|---|
| **Midnight Purple** | `#171321` | Primary dark background, adaptive icon & splash canvas |
| **Electric Purple** | `#8058E8` | Primary accent, active selections, *Who's That?* identity |
| **Coral Orange** | `#FF795F` | Primary CTAs, alerts, *Dare Roulette* identity |
| **Neon Lime** | `#E9F56C` | High-contrast status highlights, *The Impostor* identity |
| **Warm Cream** | `#F7F0E8` | Primary high-contrast text on dark surfaces |
| **Surface Purple** | `#231C32` / `#302644` | Elevated card & sheet hierarchy |

- **Brand Assets:** Full-bleed 1024×1024 **LAFDA LAB** chemistry-flask mascot (`assets/images/lafda_lab_logo.png`), Android API 26+ Adaptive Icons (`mipmap-anydpi-v26/ic_launcher.xml` + safe-zone scaled foregrounds), legacy Android `mdpi`–`xxxhdpi` icons, dark `#171321` Android launch screen, and all 15 iOS `AppIcon.appiconset` sizes.
- **Motion & Accessibility:** Centralised `AppMotion` durations/curves honouring `MediaQuery.disableAnimationsOf`, `ExcludeSemantics` on decorative `CustomPaint` graphics, live-region timer semantics, and 48dp+ touch targets verified on `360 × 640` displays.

---

## 5. Privacy & Security Baseline

- **Zero accounts or sign-up:** Nicknames only; no real names, email addresses, or phone numbers.
- **Minimal permissions:** Only `android.permission.INTERNET` (required for local Wi-Fi/Hotspot Companion sockets); **zero** camera, microphone, contacts, location, or photo-library permissions.
- **Zero ads, analytics, or telemetry:** No Firebase, no third-party tracking SDKs, no automatic cloud uploads.
- **Boundary-safe content:** All 108 prompts/dares/word packs audited against safety policy; every prompt and dare has an explicit skip path.

---

## 6. Verification & Automated Test Matrix

| Suite | File | Scope Verified |
|---|---|---|
| Smoke & Navigation | `test/app_smoke_test.dart` | Home branding, Mood filters, Party Setup 3–8 guards, Lobby, Instructions |
| Domain Engines | `test/domain/game_engines_test.dart` | `WhosThatEngine`, `DareRouletteEngine`, `BottleSpinMath`, `ImpostorEngine` rules & guards |
| Roster & Session | `test/domain/party_session_test.dart`, `player_roster_test.dart` | Nickname validation, host transfer, mode switching, session reset |
| Deck Policy & Schema | `test/data/game_deck_repository_test.dart` | JSON loading, uniqueness, boundary policy checks across all decks |
| Gameplay Flows | `test/gameplay_flows_test.dart`, `gameplay_shell_widgets_test.dart` | End-to-end offline flows for all 3 games & shared shell components |
| Batch 1–3 Suites | `dare_roulette_batch1_test.dart`, `whos_that_batch2_test.dart`, `impostor_batch3_test.dart` | Mystery cards, timed dares, defence timer, 2-beat accusation, 24-pack audit, `360×640` overflow checks |
| Batch 4 Quality | `test/batch4_quality_test.dart` | `AppFeedbackController` toggles/throttle, `GameDeckRepository` caching, shared UI states, 8-player QA journey |
| Milestone 3 Companion | `test/companion_milestone3_test.dart` | All 3 companion coordinators, wire-level privacy checks, real 3-client WebSocket loopback + token reconnect |
| Milestone 4 Persistence | `test/milestone4_recap_prefs_test.dart` | `SharedPreferencesRepository`, `NightRecapController`, cold-restart Settings persistence, `360×640` Recap UI |

- **`dart format lib test`:** Passed (0 diffs)
- **`flutter analyze`:** Passed (`No issues found!`)
- **`flutter test`:** **63 / 63 passed**
- **`flutter build apk --debug`:** Succeeded (`build/app/outputs/flutter-apk/app-debug.apk`)

---

## 7. Remaining Milestone 5 Production-Release Checklist

1. **Final Application ID:** Replace the development placeholder Android `applicationId` / iOS `PRODUCT_BUNDLE_IDENTIFIER` with the owner's final reverse-domain identifier.
2. **Release Signing:** Generate an owner-managed Android upload keystore, configure `android/key.properties` (excluded from Git), and build `flutter build appbundle --release`.
3. **Store & Compliance Assets:** Publish a hosted Privacy Policy URL, prepare Play Store feature graphic & phone screenshots, complete Data Safety / Content Rating questionnaires, and launch a Google Play Closed Testing track.
4. **Optional Future Enhancements:** Cloud relay / Firebase Realtime DB adapter behind the existing `CompanionProtocol` for remote play, and additional seasonal prompt packs.
