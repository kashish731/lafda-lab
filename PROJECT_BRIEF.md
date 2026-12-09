# Party Games App — Project Brief & Product Plan

> **Working codename:** AfterHours  
> **Naming status:** Temporary only. The final product name, logo, domain, package identity, and brand system have not been decided. Do not treat “AfterHours” as a permanent brand. Keep the name centralised and easy to replace.

## 1. Project Overview

Build an Android-first mobile app that brings several entertaining party and group games into one simple, attractive experience for friends who are physically together.

The app is for adults, primarily people around **20–30+**, with a broader adult audience in mind. Its personality should be playful, funny, social, energetic, slightly cheeky, and occasionally chaotic—without becoming explicit, harmful, invasive, or uncomfortable.

The product should help a group start playing quickly. People should understand the interface without instructions, spend very little time typing, and spend most of their time interacting with one another rather than looking at their phones.

### Product promise

**A collection of easy-to-start party games that turns ordinary hangouts into memorable nights.**

### Product principles

1. **Fast to understand:** Clear instructions, simple controls, and one obvious next action on each screen.
2. **Fun before complexity:** Prioritise laughter, surprise, social interaction, and replayability over complicated mechanics.
3. **Respectful adult humour:** Cheeky and witty is welcome; explicit, coercive, discriminatory, humiliating, or dangerous content is not.
4. **Privacy by design:** Never require users to reveal private information, share personal media, or publish results.
5. **Works in a room:** The core experience is for friends physically together.
6. **Expandable foundation:** Add games and online capabilities without rewriting the whole app.
7. **Small, polished releases:** Build and test a small MVP before expanding the catalogue.

## 2. Confirmed Product Decisions

| Area | Decision |
|---|---|
| Platform | Android first; keep the architecture portable to iOS |
| Framework | Flutter and Dart |
| Audience | Primarily adults aged 20–30+, with broader adult appeal |
| Group size | 3–8 players |
| Initial context | Friends playing in the same physical room |
| Interaction | Hybrid: one-phone pass-and-play and individual companion phones |
| Game catalogue | A mix of familiar party-game formats and original concepts |
| Tone | Playful, funny, energetic, cheeky in moderation |
| Privacy | No forced disclosure, no public profiles, no automatic media/contact access |
| Product name | “AfterHours” is a temporary codename only; revisit naming later |

### Two play modes

**A. Pass the Phone**
- One device is shared by the group.
- The app hands the device to the next player when private input is needed.
- Private screens should be concealed between turns where appropriate.
- This mode should work offline and should be the first fully working mode.

**B. Everyone Has a Phone**
- One player creates and hosts a private room.
- Other players join using a short room code or QR code.
- Each player uses their own device for secret voting, private prompts, or secret roles.
- The app synchronises the room's game state.
- This mode can require an internet connection in the MVP.
- No public matchmaking, public lobby browser, or permanent user accounts are required.

**Important scope clarification:** Build the local pass-the-phone experience first. Design clean interfaces and boundaries so companion-phone functionality can be added next. Do not build remote/internet-across-cities play in this MVP.

## 3. MVP Game Catalogue

The first release should contain **three complete, polished games**, rather than a large number of shallow or unfinished games.

### Game 1 — Who's That? (working title)

**Core idea:** The group sees a funny or cheeky prompt and privately votes for the player who best fits it. Votes are revealed together.

Example prompt:
- “Who is most likely to accidentally become a meme?”
- “Who would fall in love with someone they just met?”

Pass-the-phone flow:
1. Show the prompt.
2. Hand the device to each player in order.
3. Each player selects one person privately.
4. Hide the selection before handing over the device.
5. Reveal the votes together.
6. Show a short, playful result screen and move to the next round.

Companion-phone flow (later MVP milestone):
1. All players see the prompt on their own device.
2. Each player submits one private vote.
3. The host sees vote completion, not vote choices.
4. Reveal results only when all votes are submitted or the host ends the round.

Rules and safeguards:
- Let a group skip a prompt.
- Avoid prompts about protected traits, trauma, medical information, finances, intimate details, or other sensitive personal information.
- No compulsory explanation or confession after a reveal.

### Game 2 — Dare Roulette (working title)

**Core idea:** A random challenge is revealed. The group or selected player decides whether to accept, skip, or—if enabled by the group—reroll.

Prompt categories:
- Chill: low-pressure, silly activities.
- Cheeky: light adult humour and harmless social awkwardness.
- Chaotic: funny acting, impressions, creative performances, and absurd tasks.

Example challenge:
- “Deliver a dramatic motivational speech as a Bollywood villain.”

Rules and safeguards:
- No dangerous physical acts, illegal activity, harassment, unwanted touching, unwanted recording, or pressure to consume alcohol or other substances.
- Always allow skip.
- Never require a player to reveal a password, private message, private photo, personal secret, or identifying information.
- Do not make alcohol or substance use part of a challenge.
- Keep challenges possible in an ordinary room with no special equipment.

### Game 3 — The Impostor (working title)

**Core idea:** Most players receive the same secret word. One player is the impostor and receives only a category or contextual clue. Players give clues, discuss, and vote for who they think the impostor is.

Suggested flow:
1. Randomly assign the impostor.
2. Privately reveal each player's role/word.
3. Players take turns giving a short clue without saying the secret word.
4. Allow a short group discussion.
5. Everyone votes for the suspected impostor.
6. Reveal the impostor and optionally let them guess the secret word.
7. Show the round result and start another round.

Pass-the-phone flow:
- Reveal each player's role privately, with a “Hide” or “Next player” action.
- Do not leave the previous player's role visible when handing the device to the next player.

Companion-phone flow (later MVP milestone):
- Deliver roles privately to each joined player.
- Never expose private role assignments in the shared room state or host UI.

Balancing:
- Support groups of 3–8.
- Test and tune the 3-player variant carefully; use simplified rules if necessary.
- Keep categories and words age-appropriate for an adult social setting without becoming explicit.

## 4. Experience, Screens, and Navigation

Keep the navigation small and intuitive. Initial navigation can use three primary destinations:

- **Home:** Start a party and browse mood/category entry points.
- **Games:** View the game catalogue and rules.
- **Recap:** View saved local session summaries or awards, once implemented.

Settings should be accessible from the home screen and include content preferences, sound/haptics toggles, and privacy information.

### Primary user journey

1. Splash / app launch.
2. Home.
3. Start a party.
4. Choose Pass the Phone or Everyone Has a Phone.
5. Add 3–8 player nicknames (or create/join a companion room).
6. Choose a game and optional mood/intensity.
7. Read a very short rules screen.
8. Play rounds.
9. Show a simple end-of-game result.
10. Optional Night Recap and return to Home.

### Proposed screens

| Screen | Purpose | MVP priority |
|---|---|---|
| Splash | Brief brand/app launch screen | P1 |
| Home | Main entry point and start-party action | P1 |
| Game Library | Browse the three MVP games | P1 |
| Party Mode | Choose pass-the-phone or companion-phone mode | P1 |
| Player Setup | Add/edit/remove nicknames; enforce 3–8 players | P1 |
| Lobby | Confirm players, game, mood, and start | P1 |
| Game Instructions | Explain rules in a few short steps | P1 |
| Gameplay Shell | Shared layout for round, prompt, timer, and actions | P1 |
| Game-specific screens | Voting, dare, and secret-role interactions | P1 |
| Results | Reveal outcome and continue/replay | P1 |
| Night Recap | Optional awards and session summary | P2 |
| Settings | Sound, haptics, content options, privacy info | P1 |
| Join Room / QR | Companion-phone room joining | P2 |
| Companion Lobby | Player presence and host controls | P2 |

P1 means required for the first local playable build. P2 means the next companion-mode/retention milestone.

## 5. Visual and Interaction Direction

### Personality

- Premium, playful, social, modern, and a little mischievous.
- Not childish, corporate, overly neon, or visually cluttered.
- The product should feel like a social party experience, not a utility dashboard.

### Initial colour tokens

These are starting design tokens, not permanently locked brand colours:

| Token | Hex | Suggested use |
|---|---|---|
| Midnight | `#171321` | Main dark background |
| Electric Purple | `#8058E8` | Primary accent / active states |
| Coral | `#FF795F` | Primary CTA / playful highlights |
| Lime | `#E9F56C` | Small bursts of contrast / status |
| Warm Cream | `#F7F0E8` | Light surfaces / text contrast |
| Surface Purple | `#30263F` | Cards and elevated surfaces |

Use accessible text contrast. Do not use the accent colours for long paragraphs or low-contrast decorative text.

### Typography

- Use a bold, expressive display style for large headings.
- Use a clean, highly readable sans-serif for instructions, labels, and controls.
- Prefer locally bundled or platform-safe fonts; do not require a network connection to render the app.
- Keep typography styles centralised in the theme.

### Components

Create a reusable design system for:
- Primary, secondary, and text buttons.
- Game cards and mood cards.
- Player chips/rows and avatar placeholders.
- Prompt cards.
- Progress and round indicators.
- Voting options and reveal panels.
- Bottom navigation and app bars.
- Dialogs, snackbars, empty states, and confirmation sheets.

### Motion and feedback

- Short card flips, prompt reveals, vote reveals, and wheel/spin moments where appropriate.
- Optional sound and haptic feedback, off or conservative by default.
- Provide a reduced-motion-friendly experience.
- Never delay a player's turn with long animations.

### Usability and accessibility

- Large touch targets (aim for at least 48 logical pixels for primary controls).
- Clear labels; icons should not be the only way to understand an action.
- High-contrast text and clear selected/disabled states.
- Support typical Android phone sizes and different screen densities.
- Avoid unnecessary typing and multi-step forms.

## 6. Privacy, Safety, and Content Policy

Privacy and comfort are product requirements, not optional polish.

1. No registration or account is required for local pass-the-phone play.
2. Do not request contacts, location, camera, microphone, or photo-library permissions for the MVP.
3. Do not record audio/video or capture photos.
4. Do not automatically upload player names, prompts, votes, or results.
5. Use nicknames; do not request real names, phone numbers, email addresses, or social handles.
6. All prompts/challenges must be skippable.
7. Do not force players to reveal secrets or explain votes.
8. Do not include prompts that target protected characteristics, trauma, medical details, financial details, sexual history, intimate images, or identifying personal information.
9. Do not include dangerous, illegal, coercive, harassing, or substance-use challenges.
10. Companion rooms must use short-lived room identifiers, host controls, room expiry, and access checks.
11. Private votes and secret roles must be private to the intended player until a reveal is explicitly triggered.
12. Sharing any recap must be an explicit user action; no automatic sharing.
13. Avoid analytics, advertising SDKs, and unnecessary third-party services in the MVP.
14. Do not put secrets, service-account credentials, or API keys in source control.

## 7. Technical Direction

### Primary stack

- Flutter (Dart) for the mobile application.
- Android as the first target platform.
- Local JSON/assets for the initial prompt decks and game content.
- A small local preferences store for settings such as sound/haptics and content choices.
- Firebase Realtime Database and anonymous authentication are candidates for the later companion-phone milestone, subject to review and secure rules.

### State and navigation

Choose a maintainable, conventional Flutter architecture. A reasonable baseline is:
- `go_router` for navigation if routing complexity warrants it.
- `flutter_riverpod` for app/game state if it keeps dependencies and state flow clear.
- `shared_preferences` for simple local preferences only.

Do not add packages without a concrete reason. Prefer Flutter SDK functionality when it is sufficient. Record package choices and reasons in the README.

### Offline-first requirement

The local pass-the-phone mode must work without network access. Do not initialise Firebase in the local flow. Keep remote session logic behind a repository/service boundary so it can be introduced later.

### Game architecture

Build reusable game/session concepts rather than putting each game entirely inside one large widget. Keep game rules and state transitions separate from presentation.

Potential domain concepts:
- `Player`
- `PartySession`
- `PlayMode`
- `GameDefinition`
- `GameRound`
- `Prompt`
- `Vote`
- `PlayerRole`
- `SessionResult`

Keep models simple and avoid premature abstraction. Add only what the current milestones need.

## 8. Suggested Project Structure

Adapt this structure to the actual codebase rather than forcing unnecessary folders:

```text
lib/
  main.dart
  app/
    app.dart
    router.dart
  core/
    theme/
      app_colors.dart
      app_theme.dart
      app_text_styles.dart
    widgets/
    utilities/
  features/
    home/
    game_library/
    party_setup/
    lobby/
    gameplay/
      shared/
      whos_that/
      dare_roulette/
      impostor/
    recap/
    settings/
  data/
    local/
    repositories/
  domain/
    models/
    repositories/
assets/
  images/
  animations/
  sounds/
  games/
    whos_that.json
    dare_roulette.json
    impostor.json
test/
docs/
  PROJECT_BRIEF.md
  IMPLEMENTATION_PLAN.md
```

## 9. Roadmap and Milestones

### Milestone 0 — Environment and project foundation

- Inspect the current workspace and developer environment.
- Verify Flutter, Dart, Git, Java/JDK, Android SDK, Android command-line tools, emulator/device access, and Android Studio availability.
- Create or adapt the Flutter project safely.
- Establish package naming placeholders and centralised app metadata.
- Configure linting, formatting, assets, theme tokens, routing, and tests.
- Add project documentation and build instructions.
- Verify the starter app builds and launches.

**Completion criteria:** The app can be built and launched on an Android emulator or connected Android device; `flutter analyze` and starter tests pass, or any external blocker is clearly documented.

### Milestone 1 — UI foundation

- Splash and Home.
- Game Library with three game cards.
- Party Mode selection.
- Player Setup (3–8 players).
- Lobby.
- Settings shell.
- Reusable visual components and responsive layouts.

**Completion criteria:** A user can navigate the complete setup flow and reach a lobby. Every visible control works or is clearly marked as not yet available; no fake functional controls.

### Milestone 2 — Local game engine and three games

- Shared local party/session state.
- Who's That?
- Dare Roulette.
- The Impostor.
- Round progression, skip handling, results, and replay.
- Prompt deck validation and content review.

**Completion criteria:** All three games are playable offline in pass-the-phone mode with 3–8 players.

### Milestone 3 — Companion-phone play

- Create/join private room.
- QR and short-code joining.
- Host controls and player presence.
- Realtime game-state synchronisation.
- Private votes and role assignment.
- Room expiry, reconnection handling, and database security rules.

**Completion criteria:** A group on separate phones in the same room can complete supported games without exposing private votes or roles prematurely.

### Milestone 4 — Polish and test

- Sound and haptics controls.
- Reduced-motion support.
- Night Recap.
- Error, loading, empty, and reconnection states.
- Device testing with real groups.
- Performance and accessibility checks.

### Milestone 5 — Release preparation

- App icon and final product naming.
- Application ID/package name finalisation.
- Release signing setup (only with the owner's approval and secure handling of keys).
- Privacy policy and store listing preparation.
- Play Store internal testing build.
- iOS feasibility and portability review.

## 10. MVP Non-Goals

Do not build these in the first release:
- Remote play between different locations.
- Public matchmaking or searchable public rooms.
- User accounts, profiles, followers, or friend lists.
- Chat or direct messaging.
- User-uploaded photos, videos, or audio.
- Payments, subscriptions, or in-app purchases.
- Ads or tracking SDKs.
- AI-generated prompts at runtime.
- A large game catalogue before the first three games are polished.
- Competitive global leaderboards.

## 11. Quality Gates

Before marking any milestone complete:

- Run `dart format` on changed Dart files.
- Run `flutter analyze` and resolve issues introduced by the changes.
- Run relevant automated tests.
- Verify navigation and all visible buttons.
- Check loading, empty, error, and small-screen states where applicable.
- Confirm the app does not request unnecessary permissions.
- Confirm no credentials or secrets were added to Git.
- Update README and implementation notes.

## 12. Product Decisions Still Open

Do not silently decide these as permanent product facts. Use sensible temporary defaults and record the decision:

- Final app name and visual identity.
- Final logo and illustration style.
- Exact prompt counts and content mix for each game.
- Whether the companion-phone mode is included in the first public beta or a follow-up release.
- Exact timer and scoring rules for each game.
- Whether Night Recap is local-only or exportable.
- Final backend choice and hosting/security configuration for companion mode.
- Final Android application ID and signing setup.

## 13. Definition of a Successful First Prototype

The first prototype is successful when:

1. It launches on Android.
2. The Home screen clearly explains what the app does.
3. A user can start a party and select a play mode.
4. A user can add 3–8 nicknames and manage the player list.
5. A user can browse the three initial games and reach a lobby.
6. The visual system feels cohesive, fun, readable, and adult-oriented without being explicit.
7. The structure is ready for the local game engine without premature backend complexity.
8. The project has clear setup instructions and passes its available checks.

---

**Document status:** Initial product brief for AI-assisted development.  
**Naming note:** “AfterHours” is a temporary internal codename and must be easy to replace.
