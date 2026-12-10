import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_config.dart';
import '../../app/app_feedback_scope.dart';
import '../../app/night_recap_scope.dart';
import '../../app/party_session_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/arcade_button.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/party_brand_mark.dart';
import '../../core/widgets/player_avatar.dart';
import '../../core/widgets/stage_backdrop.dart';
import '../../core/widgets/tactile_press.dart';
import '../../data/local/game_catalog.dart';
import '../../domain/models/game_definition.dart';
import '../game_library/widgets/game_experience_sheet.dart';
import 'widgets/explore_moods_grid.dart';
import 'widgets/hero_party_artwork.dart';
import 'widgets/home_game_card.dart';
import 'widgets/home_night_recap_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeMoodPreset? _activeMood;
  GameId? _selectedGameId;

  void _toggleMood(HomeMoodPreset preset) {
    setState(() {
      if (_activeMood == preset) {
        _activeMood = null;
      } else {
        _activeMood = preset;
        _selectedGameId = preset.featuredGame;
      }
    });
  }

  void _startWithMood(HomeMoodPreset preset) {
    final sessionController = PartySessionScope.read(context);
    sessionController
      ..selectMood(preset.partyMood)
      ..selectDareCategory(preset.dareCategory)
      ..selectGame(preset.featuredGame);
    AppFeedbackScope.maybeRead(context)?.playButtonTap();
    if (sessionController.session.canEnterLobby) {
      context.push(AppRoutes.lobby);
    } else {
      context.push(AppRoutes.partySetup);
    }
  }

  void _openGamePreview(GameDefinition game) {
    setState(() => _selectedGameId = game.id);
    final sessionController = PartySessionScope.read(context);
    final hasCrew = sessionController.session.canEnterLobby;

    showGameExperienceSheet(
      context: context,
      game: game,
      hasCrew: hasCrew,
      onLaunch: () {
        sessionController.selectGame(game.id);
        AppFeedbackScope.maybeRead(context)?.playButtonTap();
        context.push(hasCrew ? AppRoutes.lobby : AppRoutes.partySetup);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = PartySessionScope.of(context).session;
    final recap = NightRecapScope.maybeOf(context);
    final recapCount = recap?.totalGamesPlayed ?? 0;
    final totalRounds = recap?.totalRoundsPlayed ?? 0;
    final crewCount = recap?.distinctPlayers.length ?? 0;
    final latestRecap = (recap != null && recap.entries.isNotEmpty)
        ? recap.entries.first
        : null;
    final ambientMotion =
        AppFeedbackScope.maybeRead(context)?.enablePlatformAudio ?? false;

    final theme = Theme.of(context);
    final visibleGames = _activeMood == null
        ? gameCatalog
        : [for (final id in _activeMood!.matchingGames) gameById(id)];
    final highlightedGame = _selectedGameId ?? session.selectedGameId;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyleFor(theme.brightness),
      child: StageBackdrop(
        stage: StageTheme.hub,
        accentOverride: _activeMood?.accent,
        secondaryOverride: _activeMood?.gradient.last,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: ContentWidth(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.sm + 2,
                  AppSpacing.screen,
                  AppSpacing.xl + 4,
                ),
                children: [
                  // A. Frosted glass top brand & quick-utility rail.
                  _TopBrandBar(
                    recapCount: recapCount,
                    onOpenRecap: () {
                      AppFeedbackScope.maybeRead(context)?.playButtonTap();
                      context.push(AppRoutes.recap);
                    },
                    onOpenSettings: () {
                      AppFeedbackScope.maybeRead(context)?.playButtonTap();
                      context.push(AppRoutes.settings);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md - 2),

                  // B. Framed neon arcade hero showcase with ambient motion & CTA.
                  _HeroShowcaseCard(
                    accentColor: _activeMood?.accent ?? AppColors.flaskMagenta,
                    ambientMotion: ambientMotion,
                    activeCrewCount: session.canEnterLobby
                        ? session.roster.count
                        : null,
                    onStartParty: () {
                      AppFeedbackScope.maybeRead(context)?.playButtonTap();
                      context.push(AppRoutes.partySetup);
                    },
                    onResumeLobby: () {
                      AppFeedbackScope.maybeRead(context)?.playButtonTap();
                      context.push(AppRoutes.lobby);
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg + 6),

                  // C. Explore Moods collector bumper deck.
                  _SectionHeading(
                    kicker: 'PICK YOUR VIBE',
                    kickerColor: _activeMood?.accent ?? AppColors.arcadeMint,
                    title: 'Explore moods',
                    trailing: _activeMood == null
                        ? null
                        : TextButton.icon(
                            onPressed: () => setState(() => _activeMood = null),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.lime,
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(Icons.close_rounded, size: 16),
                            label: const Text('Show all'),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 3),
                  ExploreMoodsGrid(
                    selectedMood: _activeMood,
                    onSelectMood: _toggleMood,
                  ),
                  AnimatedSize(
                    duration: AppMotion.effectiveDuration(
                      context,
                      AppMotion.standard,
                    ),
                    curve: AppMotion.standardCurve,
                    child: _activeMood == null
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.md),
                            child: _ActiveMoodBanner(
                              preset: _activeMood!,
                              onLaunch: () => _startWithMood(_activeMood!),
                            ),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // D. Artwork-driven game discovery lineup.
                  _SectionHeading(
                    kicker: _activeMood == null
                        ? '${gameCatalog.length} ORIGINAL GAMES'
                        : '${visibleGames.length} MATCHING ${visibleGames.length == 1 ? 'GAME' : 'GAMES'}',
                    kickerColor: _activeMood?.accent ?? AppColors.coral,
                    title: _activeMood == null
                        ? "Tonight's lineup"
                        : '${_activeMood!.title} picks',
                    trailing: _OutlinePillAction(
                      label: 'See all',
                      accent: AppColors.coral,
                      onTap: () {
                        AppFeedbackScope.maybeRead(context)?.playButtonTap();
                        context.push(AppRoutes.games);
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),
                  AnimatedSwitcher(
                    duration: AppMotion.effectiveDuration(
                      context,
                      AppMotion.standard,
                    ),
                    switchInCurve: AppMotion.standardCurve,
                    switchOutCurve: Curves.easeIn,
                    child: Column(
                      key: ValueKey(_activeMood?.name ?? 'all'),
                      children: [
                        for (final (index, game) in visibleGames.indexed)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.md,
                            ),
                            child: HomeGameCard(
                              game: game,
                              indexBadge: '0${index + 1}',
                              selected: highlightedGame == game.id,
                              statusPillLabel:
                                  _activeMood?.featuredGame == game.id
                                  ? 'TOP PICK'
                                  : null,
                              onTap: () => _openGamePreview(game),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),

                  // E. Dedicated Night Recap collector vault preview.
                  _SectionHeading(
                    kicker: 'PARTY ARCHIVE',
                    kickerColor: recapCount > 0
                        ? AppColors.lime
                        : AppColors.flaskMagenta,
                    title: 'Night Recap',
                  ),
                  const SizedBox(height: AppSpacing.sm + 3),
                  HomeNightRecapCard(
                    totalGames: recapCount,
                    totalRounds: totalRounds,
                    crewCount: crewCount,
                    latestEntry: latestRecap,
                    onOpenRecap: () => context.push(AppRoutes.recap),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _PrivacyFootnote(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBrandBar extends StatelessWidget {
  const _TopBrandBar({
    required this.recapCount,
    required this.onOpenRecap,
    required this.onOpenSettings,
  });

  final int recapCount;
  final VoidCallback onOpenRecap;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(AppRadius.card + 6),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 1.2,
        ),
        boxShadow: [
          const BoxShadow(
            color: Color(0x8807040F),
            offset: Offset(0, 6),
            blurRadius: 16,
          ),
        ],
      ),
      child: Row(
        children: [
          const Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: PartyBrandMark(iconSize: 36),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Badge(
            isLabelVisible: recapCount > 0,
            label: Text('$recapCount'),
            backgroundColor: AppColors.lime,
            textColor: AppColors.obsidian,
            child: IconButton.outlined(
              key: const Key('home-night-recap-button'),
              onPressed: onOpenRecap,
              tooltip: 'Night Recap',
              style: IconButton.styleFrom(
                side: BorderSide(
                  color: recapCount > 0
                      ? AppColors.lime.withValues(alpha: 0.78)
                      : Colors.white.withValues(alpha: 0.18),
                  width: 1.2,
                ),
                backgroundColor: AppColors.surfacePurpleHigh.withValues(
                  alpha: 0.82,
                ),
              ),
              icon: Icon(
                Icons.emoji_events_rounded,
                size: 21,
                color: recapCount > 0 ? AppColors.lime : AppColors.warmCream,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          IconButton.outlined(
            onPressed: onOpenSettings,
            tooltip: 'Settings',
            style: IconButton.styleFrom(
              side: BorderSide(
                color: Colors.white.withValues(alpha: 0.18),
                width: 1.2,
              ),
              backgroundColor: AppColors.surfacePurpleHigh.withValues(
                alpha: 0.82,
              ),
            ),
            icon: const Icon(Icons.tune_rounded, size: 21),
          ),
        ],
      ),
    );
  }
}

class _HeroShowcaseCard extends StatelessWidget {
  const _HeroShowcaseCard({
    required this.accentColor,
    required this.ambientMotion,
    required this.activeCrewCount,
    required this.onStartParty,
    required this.onResumeLobby,
  });

  final Color accentColor;
  final bool ambientMotion;
  final int? activeCrewCount;
  final VoidCallback onStartParty;
  final VoidCallback onResumeLobby;

  static const _previewAvatars = [0, 1, 2, 4];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.sheet + 4);

    return AnimatedContainer(
      duration: AppMotion.effectiveDuration(context, AppMotion.stageCrossfade),
      curve: AppMotion.standardCurve,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(const Color(0xFF28124B), accentColor, 0.16)!,
            const Color(0xFF190E30),
            const Color(0xFF120A22),
          ],
          stops: const [0.0, 0.56, 1.0],
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.44),
          width: 1.4,
        ),
        boxShadow: [
          const BoxShadow(
            color: Color(0xFF090612),
            offset: Offset(0, 5),
            blurRadius: 0,
          ),
          AppShadows.neonGlow(
            accentColor,
            alpha: 0.22,
            blur: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.sheet + 2.5),
        child: Stack(
          children: [
            // Subtle top specular rim wash simulating overhead neon bar light.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 54,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.11),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md + 2,
                AppSpacing.sm + 4,
                AppSpacing.md + 2,
                AppSpacing.md + 4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  HeroPartyArtwork(
                    height: 186,
                    accentColor: accentColor,
                    ambientMotion: ambientMotion,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  // Overlapping mini crew sticker badge.
                  Container(
                    padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
                    decoration: BoxDecoration(
                      color: AppColors.obsidian.withValues(alpha: 0.68),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: AppColors.electricPurple.withValues(alpha: 0.62),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExcludeSemantics(
                          child: SizedBox(
                            width: 22 + (_previewAvatars.length - 1) * 14.0,
                            height: 22,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                for (var i = 0; i < _previewAvatars.length; i++)
                                  Positioned(
                                    left: i * 14.0,
                                    child: PlayerAvatar(
                                      nickname:
                                          playerAvatarNames[_previewAvatars[i]],
                                      avatarIndex: _previewAvatars[i],
                                      size: 21,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            '3–8 PLAYERS · NO ACCOUNT',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 9.8,
                              letterSpacing: 0.9,
                              color: AppColors.warmCream,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),
                  // Luminous gradient headline kept as a single accessible Text node.
                  ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.white,
                        AppColors.warmCream,
                        Color(0xFFECF89B),
                      ],
                      stops: [0.0, 0.56, 1.0],
                    ).createShader(bounds),
                    child: Text(
                      "Who's ready to cause a little chaos?",
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontSize: 31.5,
                        height: 1.04,
                        letterSpacing: -0.7,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs + 3),
                  Text(
                    AppConfig.tagline,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.mutedCream,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md + 2),
                  ArcadeButton(
                    label: 'START A PARTY',
                    icon: Icons.bolt_rounded,
                    tone: ArcadeTone.lime,
                    height: 58,
                    onPressed: onStartParty,
                  ),
                  if (activeCrewCount != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: onResumeLobby,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: AppColors.lime.withValues(alpha: 0.55),
                            width: 1.3,
                          ),
                          backgroundColor: AppColors.obsidian.withValues(
                            alpha: 0.5,
                          ),
                        ),
                        icon: const Icon(
                          Icons.groups_rounded,
                          size: 20,
                          color: AppColors.lime,
                        ),
                        label: Text('Resume lobby ($activeCrewCount players)'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.kicker,
    required this.kickerColor,
    required this.title,
    this.trailing,
  });

  final String kicker;
  final Color kickerColor;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: kickerColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        AppShadows.neonGlow(
                          kickerColor,
                          alpha: 0.85,
                          blur: 8,
                          offset: Offset.zero,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      kicker,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10.2,
                        color: kickerColor,
                        letterSpacing: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(title, style: theme.textTheme.headlineSmall),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _OutlinePillAction extends StatelessWidget {
  const _OutlinePillAction({
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TactilePress(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: accent.withValues(alpha: 0.52)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 11.2,
                  letterSpacing: 0.4,
                  color: accent,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.arrow_forward_rounded, size: 13, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveMoodBanner extends StatelessWidget {
  const _ActiveMoodBanner({required this.preset, required this.onLaunch});

  final HomeMoodPreset preset;
  final VoidCallback onLaunch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final featuredTitle = gameById(preset.featuredGame).title;
    final matchCount = preset.matchingGames.length;
    final fg = preset.accent.computeLuminance() > 0.36
        ? AppColors.obsidian
        : AppColors.white;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            preset.gradient.first.withValues(alpha: 0.28),
            AppColors.surfacePurpleHigh.withValues(alpha: 0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: preset.accent.withValues(alpha: 0.78),
          width: 1.5,
        ),
        boxShadow: [
          AppShadows.neonGlow(
            preset.accent,
            alpha: 0.24,
            blur: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: 38,
              height: 38,
              child: Image.asset(
                preset.assetPath,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    Icon(preset.icon, color: preset.accent, size: 24),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vibe set to ${preset.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
                Text(
                  'Top pick: $featuredTitle · $matchCount '
                  '${matchCount == 1 ? 'game' : 'games'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11.6,
                    color: AppColors.warmCream.withValues(alpha: 0.84),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          FilledButton(
            onPressed: onLaunch,
            style: FilledButton.styleFrom(
              backgroundColor: preset.accent,
              foregroundColor: fg,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            ),
            child: const Text('Start'),
          ),
        ],
      ),
    );
  }
}

class _PrivacyFootnote extends StatelessWidget {
  const _PrivacyFootnote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs + 4,
        ),
        decoration: BoxDecoration(
          color: AppColors.obsidian.withValues(alpha: 0.52),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline_rounded, size: 14, color: muted),
            const SizedBox(width: AppSpacing.xs + 2),
            Flexible(
              child: Text(
                'Offline pass-the-phone & local Wi-Fi. No accounts, no tracking.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: muted,
                  fontSize: 11.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
