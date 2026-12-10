import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_feedback_scope.dart';
import '../../app/party_session_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/arcade_button.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/stage_backdrop.dart';
import '../../core/widgets/tactile_press.dart';
import '../../data/local/game_catalog.dart';
import '../../domain/models/game_definition.dart';
import 'widgets/dare_roulette_showcase_card.dart';
import 'widgets/game_experience_sheet.dart';
import 'widgets/impostor_showcase_card.dart';
import 'widgets/whos_that_showcase_card.dart';

/// Editorial discovery gallery presenting each LAFDA LAB game as its own
/// distinct entertainment world with dynamic room-lighting backdrop shifts.
class GameLibraryScreen extends StatefulWidget {
  const GameLibraryScreen({super.key});

  @override
  State<GameLibraryScreen> createState() => _GameLibraryScreenState();
}

class _GameLibraryScreenState extends State<GameLibraryScreen> {
  static const _displayOrder = [
    GameId.dareRoulette,
    GameId.whosThat,
    GameId.impostor,
  ];

  GameId? _selectedGameId;
  GameId? _filterGameId;

  GameId _effectiveSelected(GameId sessionGameId) =>
      _selectedGameId ?? sessionGameId;

  void _selectGame(GameId gameId) {
    setState(() => _selectedGameId = gameId);
  }

  void _setFilter(GameId? gameId) {
    setState(() {
      _filterGameId = gameId;
      if (gameId != null) {
        _selectedGameId = gameId;
      }
    });
  }

  void _launchGame(BuildContext context, GameId gameId) {
    final sessionController = PartySessionScope.read(context);
    final hasCrew = sessionController.session.canEnterLobby;
    sessionController.selectGame(gameId);
    context.push(hasCrew ? AppRoutes.lobby : AppRoutes.partySetup);
  }

  void _openPreview(BuildContext context, GameDefinition game) {
    _selectGame(game.id);
    final hasCrew = PartySessionScope.read(context).session.canEnterLobby;
    showGameExperienceSheet(
      context: context,
      game: game,
      hasCrew: hasCrew,
      onLaunch: () {
        AppFeedbackScope.maybeRead(context)?.playButtonTap();
        _launchGame(context, game.id);
      },
    );
  }

  Widget _buildShowcaseCard(
    BuildContext context,
    GameId gameId, {
    required bool selected,
  }) {
    final game = gameById(gameId);
    return switch (gameId) {
      GameId.dareRoulette => DareRouletteShowcaseCard(
        game: game,
        selected: selected,
        onSelect: () => _selectGame(gameId),
        onPreview: () => _openPreview(context, game),
        onPlay: () => _launchGame(context, gameId),
      ),
      GameId.whosThat => WhosThatShowcaseCard(
        game: game,
        selected: selected,
        onSelect: () => _selectGame(gameId),
        onPreview: () => _openPreview(context, game),
        onPlay: () => _launchGame(context, gameId),
      ),
      GameId.impostor => ImpostorShowcaseCard(
        game: game,
        selected: selected,
        onSelect: () => _selectGame(gameId),
        onPreview: () => _openPreview(context, game),
        onPlay: () => _launchGame(context, gameId),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = PartySessionScope.of(context).session;
    final hasCrew = session.canEnterLobby;
    final selectedId = _effectiveSelected(session.selectedGameId);
    final selectedGame = gameById(selectedId);
    final visibleIds = _filterGameId == null ? _displayOrder : [_filterGameId!];

    final (
      stage,
      accentOverride,
      ctaTone,
      ctaIcon,
      accentColor,
    ) = switch (selectedId) {
      GameId.dareRoulette => (
        StageTheme.darePit,
        AppColors.coral,
        ArcadeTone.coral,
        Icons.casino_rounded,
        AppColors.coral,
      ),
      GameId.whosThat => (
        StageTheme.studioShow,
        AppColors.electricPurple,
        ArcadeTone.lime,
        Icons.how_to_vote_rounded,
        AppColors.lime,
      ),
      GameId.impostor => (
        StageTheme.impostorLab,
        const Color(0xFF9F7BFF),
        ArcadeTone.purple,
        Icons.search_rounded,
        const Color(0xFF9F7BFF),
      ),
    };

    return StageBackdrop(
      stage: stage,
      accentOverride: accentOverride,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Games'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.screen),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.obsidian.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.55),
                  ),
                ),
                child: Text(
                  '${gameCatalog.length} WORLDS',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 9.8,
                    letterSpacing: 1.0,
                    color: accentColor,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.xs,
              AppSpacing.screen,
              AppSpacing.xl,
            ),
            children: [
              Text(
                'Pick your night.',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontSize: 28,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Three distinct party rooms for 3–8 friends. Tap a world to '
                'preview its vibe or dive straight in.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.mutedCream,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Quick-switch world filter bar (all 4 worlds stay visible).
              Wrap(
                spacing: 6,
                runSpacing: 8,
                children: [
                  _WorldFilterPill(
                    key: const Key('library-filter-all'),
                    label: 'All',
                    icon: Icons.grid_view_rounded,
                    accent: AppColors.warmCream,
                    selected: _filterGameId == null,
                    onTap: () => _setFilter(null),
                  ),
                  _WorldFilterPill(
                    key: const Key('library-filter-dareRoulette'),
                    label: 'Dare',
                    icon: Icons.local_fire_department_rounded,
                    accent: AppColors.coral,
                    selected: _filterGameId == GameId.dareRoulette,
                    onTap: () => _setFilter(GameId.dareRoulette),
                  ),
                  _WorldFilterPill(
                    key: const Key('library-filter-whosThat'),
                    label: "Who's That?",
                    icon: Icons.how_to_vote_rounded,
                    accent: AppColors.lime,
                    selected: _filterGameId == GameId.whosThat,
                    onTap: () => _setFilter(GameId.whosThat),
                  ),
                  _WorldFilterPill(
                    key: const Key('library-filter-impostor'),
                    label: 'Impostor',
                    icon: Icons.folder_special_rounded,
                    accent: const Color(0xFF9F7BFF),
                    selected: _filterGameId == GameId.impostor,
                    onTap: () => _setFilter(GameId.impostor),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md + 4),

              // Distinct bespoke entertainment cards.
              AnimatedSwitcher(
                duration: AppMotion.effectiveDuration(
                  context,
                  AppMotion.standard,
                ),
                switchInCurve: AppMotion.standardCurve,
                switchOutCurve: Curves.easeIn,
                child: Column(
                  key: ValueKey(_filterGameId?.name ?? 'all'),
                  children: [
                    for (final id in visibleIds)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppSpacing.lg - 2,
                        ),
                        child: _buildShowcaseCard(
                          context,
                          id,
                          selected: selectedId == id,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.obsidian.withValues(alpha: 0.86),
            border: Border(
              top: BorderSide(
                color: accentColor.withValues(alpha: 0.42),
                width: 1.2,
              ),
            ),
          ),
          child: SafeArea(
            child: ContentWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.sm + 4,
                  AppSpacing.screen,
                  AppSpacing.md,
                ),
                child: ArcadeButton(
                  buttonKey: const Key('library-launch-selected'),
                  label: hasCrew
                      ? 'PLAY ${selectedGame.title.toUpperCase()} IN LOBBY'
                      : 'PLAY ${selectedGame.title.toUpperCase()}',
                  icon: ctaIcon,
                  tone: ctaTone,
                  height: 56,
                  onPressed: () {
                    AppFeedbackScope.maybeRead(context)?.playButtonTap();
                    _launchGame(context, selectedId);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorldFilterPill extends StatelessWidget {
  const _WorldFilterPill({
    super.key,
    required this.label,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? (accent.computeLuminance() > 0.36
              ? AppColors.obsidian
              : AppColors.white)
        : AppColors.warmCream;

    return Semantics(
      button: true,
      selected: selected,
      child: TactilePress(
        child: InkWell(
          onTap: () {
            AppFeedbackScope.maybeRead(context)?.playSelect();
            onTap();
          },
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: AnimatedContainer(
            duration: AppMotion.effectiveDuration(context, AppMotion.fast),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7.5),
            decoration: BoxDecoration(
              color: selected
                  ? accent
                  : AppColors.obsidian.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected ? accent : Colors.white.withValues(alpha: 0.18),
                width: selected ? 1.6 : 1.1,
              ),
              boxShadow: selected
                  ? [
                      AppShadows.neonGlow(
                        accent,
                        alpha: 0.34,
                        blur: 14,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13.5, color: selected ? fg : accent),
                const SizedBox(width: 4.5),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(fontSize: 10.3, letterSpacing: 0.2, color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
