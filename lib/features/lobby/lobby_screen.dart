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
import '../../core/widgets/game_card.dart';
import '../../core/widgets/player_avatar.dart';
import '../../core/widgets/stage_backdrop.dart';
import '../../core/widgets/sticker_stamp.dart';
import '../../core/widgets/tactile_press.dart';
import '../../data/local/game_catalog.dart';
import '../../domain/models/dare_category.dart';
import '../../domain/models/game_definition.dart';
import '../../domain/models/party_mood.dart';
import '../../domain/models/player.dart';
import 'widgets/mood_option_card.dart';

/// Pre-game backstage party lounge: showcases the active game world's hero
/// artwork, arranges 3–8 friends into individual glowing avatar gathering pods
/// with clear Host identity, lets the group switch games/categories live, and
/// transitions straight into the instructions or Round 1 launch curtain.
class LobbyScreen extends StatelessWidget {
  const LobbyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = PartySessionScope.of(context);
    final session = controller.session;
    final players = session.roster.players;
    final selectedGameId = session.selectedGameId;
    final selectedGame = gameById(selectedGameId);
    final isDareRoulette = selectedGameId == GameId.dareRoulette;
    final categories = DareCategory.values;
    final activeSettingLabel = isDareRoulette
        ? '${session.dareCategory.label} dares'
        : '${session.mood.label} vibe';
    final accent = selectedGameId.accent;
    final hostName = session.hostPlayer?.nickname;

    return StageBackdrop(
      stage: selectedGameId.stageTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Party lobby'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.screen),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.obsidian.withValues(alpha: 0.64),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: AppColors.lime.withValues(alpha: 0.56),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.lime,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'READY',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 9.4,
                        letterSpacing: 1.0,
                        color: AppColors.lime,
                      ),
                    ),
                  ],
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
              // 1. Theatrical featured-game hero banner synced to active selection.
              AnimatedSwitcher(
                duration: AppMotion.effectiveDuration(
                  context,
                  AppMotion.standard,
                ),
                switchInCurve: AppMotion.standardCurve,
                child: _SelectedGameHeroStage(
                  key: ValueKey(selectedGameId),
                  game: selectedGame,
                  settingLabel: activeSettingLabel,
                  playerCount: players.length,
                ),
              ),
              const SizedBox(height: AppSpacing.md + 4),

              // 2. Social crew gathering pod grid (3–8 individual player stages).
              _CrewGatheringLounge(
                players: players,
                hostPlayerId: session.hostPlayer?.id,
                hostName: hostName,
                accentColor: accent,
                onEditPlayers: () {
                  AppFeedbackScope.maybeRead(context)?.playButtonTap();
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.partySetup);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.lg + 2),

              // 3. Visual 3-game marquee switcher strip.
              _LobbySectionHeader(
                kicker: 'SWITCH WORLD',
                title: 'Pick a game',
                accent: accent,
              ),
              const SizedBox(height: AppSpacing.sm + 4),
              for (final game in gameCatalog)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
                  child: _LobbyGameSwitchTile(
                    key: Key('lobby-game-${game.id.name}'),
                    game: game,
                    selected: selectedGameId == game.id,
                    onTap: () => controller.selectGame(game.id),
                  ),
                ),
              const SizedBox(height: AppSpacing.md + 2),

              // 4. Vibe or Dare Roulette category heat selector.
              _LobbySectionHeader(
                kicker: isDareRoulette ? 'INTENSITY HEAT' : 'ROOM ENERGY',
                title: isDareRoulette ? 'Pick dare category' : 'Set the vibe',
                accent: accent,
              ),
              const SizedBox(height: AppSpacing.sm + 4),
              AnimatedSwitcher(
                duration: AppMotion.effectiveDuration(
                  context,
                  AppMotion.standard,
                ),
                child: isDareRoulette
                    ? Column(
                        key: const ValueKey('dare-categories'),
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: DareCategoryCard(
                                  key: Key(
                                    'lobby-dare-category-${categories[0].name}',
                                  ),
                                  category: categories[0],
                                  selected:
                                      session.dareCategory == categories[0],
                                  onSelected: () => controller
                                      .selectDareCategory(categories[0]),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm + 4),
                              Expanded(
                                child: DareCategoryCard(
                                  key: Key(
                                    'lobby-dare-category-${categories[1].name}',
                                  ),
                                  category: categories[1],
                                  selected:
                                      session.dareCategory == categories[1],
                                  onSelected: () => controller
                                      .selectDareCategory(categories[1]),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm + 2),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: DareCategoryCard(
                                  key: Key(
                                    'lobby-dare-category-${categories[2].name}',
                                  ),
                                  category: categories[2],
                                  selected:
                                      session.dareCategory == categories[2],
                                  onSelected: () => controller
                                      .selectDareCategory(categories[2]),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm + 4),
                              Expanded(
                                child: DareCategoryCard(
                                  key: Key(
                                    'lobby-dare-category-${categories[3].name}',
                                  ),
                                  category: categories[3],
                                  selected:
                                      session.dareCategory == categories[3],
                                  onSelected: () => controller
                                      .selectDareCategory(categories[3]),
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    : Column(
                        key: const ValueKey('party-moods'),
                        children: [
                          for (final mood in PartyMood.values)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm + 2,
                              ),
                              child: MoodOptionCard(
                                key: Key('lobby-mood-${mood.name}'),
                                mood: mood,
                                selected: session.mood == mood,
                                onSelected: () => controller.selectMood(mood),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _LobbyLaunchDeck(
          summary:
              '${players.length} players · ${selectedGame.title} · $activeSettingLabel',
          accent: accent,
          tone: selectedGameId.buttonTone,
          canQuickStart: selectedGame.isPlayable,
          onInstructions: () {
            AppFeedbackScope.maybeRead(context)?.playButtonTap();
            context.push(AppRoutes.instructions);
          },
          onQuickStart: () {
            AppFeedbackScope.maybeRead(context)?.playReveal();
            context.go(playRouteForGame(selectedGameId));
          },
        ),
      ),
    );
  }
}

class _SelectedGameHeroStage extends StatelessWidget {
  const _SelectedGameHeroStage({
    super.key,
    required this.game,
    required this.settingLabel,
    required this.playerCount,
  });

  final GameDefinition game;
  final String settingLabel;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = game.id.accent;
    final radius = BorderRadius.circular(AppRadius.card + 8);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4.5),
      child: Container(
        key: const Key('lobby-hero-stage'),
        height: 172,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: accent.withValues(alpha: 0.85), width: 2.0),
          boxShadow: [
            BoxShadow(
              color: game.id.ledgeColor,
              offset: const Offset(0, 4.5),
              blurRadius: 0,
            ),
            AppShadows.neonGlow(
              accent,
              alpha: 0.34,
              blur: 26,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card + 6),
          child: Stack(
            fit: StackFit.expand,
            children: [
              GamePosterArtwork(gameId: game.id, scrimStrength: 0.86),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md + 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.obsidian.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.65),
                            ),
                          ),
                          child: Text(
                            'NOW QUEUED',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 8.8,
                              letterSpacing: 1.0,
                              color: accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: StickerStamp(
                            label: game.id.stampLabel,
                            backgroundColor: game.id.stampColor,
                            fontSize: 9.2,
                            angle: -0.025,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    FractionallySizedBox(
                      widthFactor: 0.66,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            game.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontSize: 26,
                              height: 1.04,
                              color: AppColors.white,
                              shadows: AppShadows.displayTextDepth,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _HeroPill(
                                icon: Icons.bolt_rounded,
                                label: settingLabel,
                                accent: accent,
                              ),
                              _HeroPill(
                                icon: Icons.groups_rounded,
                                label: '$playerCount',
                                accent: AppColors.warmCream,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({
    required this.icon,
    required this.label,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: accent.withValues(alpha: 0.52)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: accent),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(fontSize: 9.8, letterSpacing: 0.3, color: accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _CrewGatheringLounge extends StatelessWidget {
  const _CrewGatheringLounge({
    required this.players,
    required this.hostPlayerId,
    required this.hostName,
    required this.accentColor,
    required this.onEditPlayers,
  });

  final List<Player> players;
  final String? hostPlayerId;
  final String? hostName;
  final Color accentColor;
  final VoidCallback onEditPlayers;

  int _columnsFor(int count) {
    if (count <= 3) return 3;
    if (count == 4) return 4;
    if (count <= 6) return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.card + 6);
    final cols = _columnsFor(players.length);
    final avatarSize = cols == 4 ? 44.0 : 52.0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(AppColors.surfacePurpleHigh, accentColor, 0.14)!,
            const Color(0xFF170F29),
          ],
        ),
        border: Border.all(
          color: AppColors.lime.withValues(alpha: 0.48),
          width: 1.4,
        ),
        boxShadow: [
          const BoxShadow(
            color: Color(0xFF090612),
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
          AppShadows.neonGlow(
            AppColors.lime,
            alpha: 0.12,
            blur: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppColors.lime,
                            shape: BoxShape.circle,
                            boxShadow: [
                              AppShadows.neonGlow(
                                AppColors.lime,
                                alpha: 0.78,
                                blur: 8,
                                offset: Offset.zero,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            "Tonight's crew · ${players.length}",
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppColors.white,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hostName == null
                          ? 'Pass the Phone · Offline ready'
                          : 'Host: $hostName · Pass the Phone',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedCream,
                        fontSize: 11.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.24),
                    width: 1.2,
                  ),
                ),
                onPressed: onEditPlayers,
                icon: const Icon(Icons.edit_rounded, size: 14),
                label: const Text('Edit'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 8.0;
              final podWidth = (constraints.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                alignment: WrapAlignment.center,
                children: [
                  for (final player in players)
                    SizedBox(
                      width: podWidth,
                      child: _LobbyPlayerPod(
                        player: player,
                        isHost: player.id == hostPlayerId,
                        avatarSize: avatarSize,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LobbyPlayerPod extends StatelessWidget {
  const _LobbyPlayerPod({
    required this.player,
    required this.isHost,
    required this.avatarSize,
  });

  final Player player;
  final bool isHost;
  final double avatarSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = playerAvatarColor(player.avatarIndex);
    final persona =
        playerAvatarNames[player.avatarIndex.abs() % playerAvatarNames.length];

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 11, 6, 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card - 1),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: isHost ? 0.24 : 0.14),
            AppColors.obsidian.withValues(alpha: 0.66),
          ],
        ),
        border: Border.all(
          color: isHost
              ? AppColors.lime.withValues(alpha: 0.88)
              : color.withValues(alpha: 0.36),
          width: isHost ? 1.7 : 1.0,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PlayerAvatar(
            nickname: player.nickname,
            avatarIndex: player.avatarIndex,
            size: avatarSize,
            isHost: isHost,
            highlighted: isHost,
          ),
          const SizedBox(height: 6),
          Text(
            player.nickname,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w800,
              fontSize: 11.8,
            ),
          ),
          const SizedBox(height: 3),
          SizedBox(
            height: 15,
            child: Center(
              child: isHost
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lime,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        'HOST',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 7.6,
                          letterSpacing: 0.8,
                          color: AppColors.obsidian,
                        ),
                      ),
                    )
                  : Text(
                      persona,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 9.6,
                        height: 1.1,
                        color: color.withValues(alpha: 0.88),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LobbyGameSwitchTile extends StatelessWidget {
  const _LobbyGameSwitchTile({
    super.key,
    required this.game,
    required this.selected,
    required this.onTap,
  });

  final GameDefinition game;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = game.id.accent;
    final radius = BorderRadius.circular(AppRadius.card + 2);
    final fast = AppMotion.effectiveDuration(context, AppMotion.fast);

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: TactilePress(
        child: AnimatedOpacity(
          duration: fast,
          opacity: selected ? 1.0 : 0.78,
          child: AnimatedContainer(
            duration: fast,
            height: 78,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? accent : accent.withValues(alpha: 0.34),
                width: selected ? 2.2 : 1.15,
              ),
              boxShadow: [
                const BoxShadow(
                  color: Color(0xFF090612),
                  offset: Offset(0, 3),
                  blurRadius: 0,
                ),
                if (selected)
                  AppShadows.neonGlow(
                    accent,
                    alpha: 0.30,
                    blur: 18,
                    offset: const Offset(0, 6),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    AppFeedbackScope.maybeRead(context)?.playSelect();
                    onTap();
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GamePosterArtwork(gameId: game.id, scrimStrength: 0.90),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm + 2,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    game.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: AppColors.white,
                                          fontSize: 17,
                                          shadows: AppShadows.tileTitleDepth,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${game.id.highlightTag} · ${game.id.secondaryMeta}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 11.6,
                                      color: AppColors.warmCream.withValues(
                                        alpha: 0.86,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: selected ? 10 : 6,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.lime
                                    : AppColors.obsidian.withValues(
                                        alpha: 0.72,
                                      ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.obsidian
                                      : Colors.white.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    selected
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    size: 14,
                                    color: selected
                                        ? AppColors.obsidian
                                        : AppColors.warmCream,
                                  ),
                                  if (selected) ...[
                                    const SizedBox(width: 4),
                                    Text(
                                      'PICKED',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontSize: 9.2,
                                            color: AppColors.obsidian,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LobbySectionHeader extends StatelessWidget {
  const _LobbySectionHeader({
    required this.kicker,
    required this.title,
    required this.accent,
  });

  final String kicker;
  final String title;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              kicker,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 9.8,
                letterSpacing: 1.15,
                color: accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(title, style: theme.textTheme.headlineSmall),
      ],
    );
  }
}

class _LobbyLaunchDeck extends StatelessWidget {
  const _LobbyLaunchDeck({
    required this.summary,
    required this.accent,
    required this.tone,
    required this.canQuickStart,
    required this.onInstructions,
    required this.onQuickStart,
  });

  final String summary;
  final Color accent;
  final ArcadeTone tone;
  final bool canQuickStart;
  final VoidCallback onInstructions;
  final VoidCallback onQuickStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.88),
        border: Border(
          top: BorderSide(color: accent.withValues(alpha: 0.45), width: 1.2),
        ),
      ),
      child: SafeArea(
        child: ContentWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm + 2,
              AppSpacing.screen,
              AppSpacing.xs + 2,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  summary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11.4,
                    color: AppColors.mutedCream,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs + 3),
                ArcadeButton(
                  label: 'Next: How to play',
                  icon: Icons.bolt_rounded,
                  tone: tone,
                  height: 56,
                  onPressed: onInstructions,
                ),
                if (canQuickStart)
                  TextButton(
                    key: const Key('lobby-quick-start'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.warmCream.withValues(
                        alpha: 0.82,
                      ),
                      minimumSize: const Size(double.infinity, 34),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: onQuickStart,
                    child: const Text('Skip rules · Jump straight in'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
