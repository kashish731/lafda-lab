import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_feedback_scope.dart';
import '../../app/night_recap_scope.dart';
import '../../app/party_session_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ambient_backdrop.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/game_card.dart';
import '../../core/widgets/game_emblem.dart';
import '../../core/widgets/party_brand_mark.dart';
import '../../core/widgets/tactile_press.dart';
import '../../data/local/game_catalog.dart';
import '../../domain/models/game_definition.dart';
import 'widgets/explore_moods_grid.dart';
import 'widgets/hero_party_artwork.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeMoodPreset? _activeMood;

  void _toggleMood(HomeMoodPreset preset) {
    setState(() {
      _activeMood = _activeMood == preset ? null : preset;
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
    final sessionController = PartySessionScope.read(context);
    final hasCrew = sessionController.session.canEnterLobby;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final scheme = theme.colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.xs,
              AppSpacing.screen,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GameEmblem(gameId: game.id, size: 56),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            game.title,
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${game.minPlayers}–${game.maxPlayers} players · '
                            '${game.id.highlightTag}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(game.summary, style: theme.textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.md),
                for (final (i, step) in game.howItWorks.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: game.id.accent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(step, style: theme.textTheme.bodyMedium),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      sessionController.selectGame(game.id);
                      AppFeedbackScope.maybeRead(context)?.playButtonTap();
                      context.push(
                        hasCrew ? AppRoutes.lobby : AppRoutes.partySetup,
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      hasCrew
                          ? 'PLAY IN LOBBY'
                          : 'PLAY ${game.title.toUpperCase()}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = PartySessionScope.of(context).session;
    final recapCount =
        NightRecapScope.maybeRead(context)?.totalGamesPlayed ?? 0;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final visibleGames = _activeMood == null
        ? gameCatalog
        : gameCatalog
              .where((g) => _activeMood!.matchingGames.contains(g.id))
              .toList(growable: false);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyleFor(theme.brightness),
      child: AmbientBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: ContentWidth(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.md,
                  AppSpacing.screen,
                  AppSpacing.xl,
                ),
                children: [
                  // A. Branding + Night Recap + Settings header.
                  Row(
                    children: [
                      const Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: PartyBrandMark(),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Badge(
                        isLabelVisible: recapCount > 0,
                        label: Text('$recapCount'),
                        backgroundColor: AppColors.lime,
                        textColor: AppColors.midnight,
                        child: IconButton.outlined(
                          key: const Key('home-night-recap-button'),
                          onPressed: () {
                            AppFeedbackScope.maybeRead(context)
                                ?.playButtonTap();
                            context.push(AppRoutes.recap);
                          },
                          tooltip: 'Night Recap',
                          style: IconButton.styleFrom(
                            side: BorderSide(color: scheme.outline),
                            backgroundColor: scheme.surfaceContainer,
                          ),
                          icon: const Icon(Icons.auto_awesome_rounded),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs + 2),
                      IconButton.outlined(
                        onPressed: () {
                          AppFeedbackScope.maybeRead(context)?.playButtonTap();
                          context.push(AppRoutes.settings);
                        },
                        tooltip: 'Settings',
                        style: IconButton.styleFrom(
                          side: BorderSide(color: scheme.outline),
                          backgroundColor: scheme.surfaceContainer,
                        ),
                        icon: const Icon(Icons.tune_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // B + C. Hero card with custom artwork & primary CTA.
                  _HeroCard(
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
                  const SizedBox(height: AppSpacing.xl),

                  // E. Explore Moods (functional filter + quick launch).
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Explore moods',
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      if (_activeMood != null)
                        TextButton(
                          onPressed: () => setState(() => _activeMood = null),
                          child: const Text('Show all'),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),
                  ExploreMoodsGrid(
                    selectedMood: _activeMood,
                    onSelectMood: _toggleMood,
                  ),
                  if (_activeMood != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _ActiveMoodBanner(
                      preset: _activeMood!,
                      onLaunch: () => _startWithMood(_activeMood!),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),

                  // D. Game Discovery.
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _activeMood == null
                              ? "Tonight's lineup"
                              : '${_activeMood!.title} picks',
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          AppFeedbackScope.maybeRead(context)?.playButtonTap();
                          context.push(AppRoutes.games);
                        },
                        child: const Text('See all'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  for (final game in visibleGames)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: GameCard(
                        game: game,
                        onTap: () => _openGamePreview(game),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.sm),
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

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.activeCrewCount,
    required this.onStartParty,
    required this.onResumeLobby,
  });

  final int? activeCrewCount;
  final VoidCallback onStartParty;
  final VoidCallback onResumeLobby;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadius.card + 4),
        border: Border.all(
          color: AppColors.electricPurple.withValues(alpha: 0.35),
          width: 1.25,
        ),
      ),
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HeroPartyArtwork(),
          const SizedBox(height: AppSpacing.md + 2),
          Text(
            "Who's ready to cause a little chaos?",
            style: theme.textTheme.displayMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Gather your people. Let the games begin.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg - 4),
          TactilePress(
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onStartParty,
                icon: const Icon(Icons.auto_awesome_rounded),
                label: const Text('START A PARTY'),
              ),
            ),
          ),
          if (activeCrewCount != null) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onResumeLobby,
                icon: const Icon(Icons.groups_rounded, size: 20),
                label: Text('Resume lobby ($activeCrewCount players)'),
              ),
            ),
          ],
        ],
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
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 4,
      ),
      decoration: BoxDecoration(
        color: preset.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.button),
        border: Border.all(color: preset.accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(preset.icon, color: preset.accent, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Vibe set to ${preset.title}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: onLaunch,
            style: TextButton.styleFrom(foregroundColor: preset.accent),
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
    return Row(
      children: [
        Icon(Icons.lock_outline_rounded, size: 16, color: muted),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            '100% offline pass-the-phone. No accounts, no tracking.',
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ),
      ],
    );
  }
}
