import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_config.dart';
import '../../app/app_feedback_scope.dart';
import '../../app/night_recap_controller.dart';
import '../../app/night_recap_scope.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_state_views.dart';
import '../../core/widgets/arcade_button.dart';
import '../../core/widgets/arcade_surface.dart';
import '../../core/widgets/celebration_burst_overlay.dart';
import '../../core/widgets/content_width.dart';
import '../../core/widgets/game_card.dart';
import '../../core/widgets/game_emblem.dart';
import '../../core/widgets/party_brand_mark.dart';
import '../../core/widgets/player_avatar.dart';
import '../../core/widgets/stage_backdrop.dart';
import '../../core/widgets/sticker_stamp.dart';
import '../../core/widgets/tactile_press.dart';
import '../../data/local/game_catalog.dart';
import '../../domain/models/game_definition.dart';
import '../../domain/models/night_recap.dart';
import 'widgets/night_recap_analytics.dart';
import 'widgets/night_story_share_sheet.dart';

/// Wrapped-style local Night Recap summarising completed sessions from *Who's
/// That?*, *Dare Roulette*, and *The Impostor*, paired with a privacy-safe 9:16
/// portrait Instagram Story share studio.
///
/// Stored strictly on-device; exporting or copying is always user-initiated,
/// and secret words, contextual hints, and private ballots are never displayed
/// or exported.
class NightRecapScreen extends StatefulWidget {
  const NightRecapScreen({super.key});

  @override
  State<NightRecapScreen> createState() => _NightRecapScreenState();
}

class _NightRecapScreenState extends State<NightRecapScreen> {
  GameId? _activeFilter;

  Future<void> _confirmClear(
    BuildContext context,
    NightRecapController recap,
  ) async {
    AppFeedbackScope.maybeRead(context)?.playButtonTap();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Night Recap?'),
        content: const Text(
          'This removes saved game highlights from this phone. '
          'Your current party roster stays untouched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep recap'),
          ),
          FilledButton(
            key: const Key('confirm-clear-recap-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (mounted) setState(() => _activeFilter = null);
      await recap.clearAll();
    }
  }

  void _copySummary(BuildContext context, NightRecapController recap) {
    final text = recap.buildShareableSummary();
    Clipboard.setData(ClipboardData(text: text));
    AppFeedbackScope.maybeRead(context)?.playSelect();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Night recap copied to clipboard!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recap = NightRecapScope.of(context);
    final entries = recap.entries;
    final analytics = NightRecapAnalytics.fromEntries(entries);
    final effectiveFilter =
        _activeFilter != null &&
            entries.any((entry) => entry.gameId == _activeFilter)
        ? _activeFilter
        : null;
    final visibleEntries = effectiveFilter == null
        ? entries
        : entries
              .where((entry) => entry.gameId == effectiveFilter)
              .toList(growable: false);

    return StageBackdrop(
      stage: StageTheme.recapVault,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Night Recap'),
          actions: [
            if (!recap.isEmpty) ...[
              IconButton(
                key: const Key('appbar-story-card-button'),
                tooltip: 'Story share card',
                onPressed: () => showNightStoryShareSheet(
                  context,
                  entries: entries,
                  analytics: analytics,
                ),
                icon: const Icon(
                  Icons.auto_awesome_motion_rounded,
                  color: AppColors.lime,
                ),
              ),
              IconButton(
                key: const Key('clear-recap-icon-button'),
                tooltip: 'Clear Night Recap',
                onPressed: () => _confirmClear(context, recap),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ],
        ),
        body: ContentWidth(
          child: recap.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.screen),
                    child: AppEmptyState(
                      icon: Icons.auto_awesome_rounded,
                      useMascot: true,
                      title: 'No memories logged yet',
                      message:
                          'Finish a round of Who\'s That?, Dare Roulette, or '
                          'The Impostor and your night\'s best moments, '
                          'awards, and 9:16 Story card will unlock right here.',
                      actionLabel: 'Start a party',
                      onAction: () {
                        AppFeedbackScope.maybeRead(context)?.playButtonTap();
                        context.push(AppRoutes.partySetup);
                      },
                    ),
                  ),
                )
              : SingleChildScrollView(
                  key: const Key('night-recap-scroll-view'),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.xs,
                    AppSpacing.screen,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _WrappedHeroPoster(recap: recap, analytics: analytics),
                      const SizedBox(height: AppSpacing.md + 2),
                      _StoryCardLaunchBanner(
                        analytics: analytics,
                        onTap: () => showNightStoryShareSheet(
                          context,
                          entries: entries,
                          analytics: analytics,
                        ),
                      ),
                      if (analytics.achievements.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        _RecapSectionHeader(
                          icon: Icons.military_tech_rounded,
                          label: 'PLAYER ACHIEVEMENTS',
                          color: AppColors.warmAmber,
                          trailing: '${analytics.achievements.length} HONOURED',
                        ),
                        const SizedBox(height: AppSpacing.sm + 2),
                        for (var i = 0; i < analytics.achievements.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: _PlayerAchievementTile(
                              rank: _achievementRank(analytics.achievements, i),
                              summary: analytics.achievements[i],
                            ),
                          ),
                      ],
                      if (analytics.awards.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md + 4),
                        _RecapSectionHeader(
                          icon: Icons.workspace_premium_rounded,
                          label: 'GAME AWARDS',
                          color: AppColors.flaskMagenta,
                          trailing: '${analytics.awards.length} EARNED',
                        ),
                        const SizedBox(height: AppSpacing.sm + 2),
                        for (final award in analytics.awards)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: _GameAwardShelfCard(
                              award: award,
                              analytics: analytics,
                            ),
                          ),
                      ],
                      const SizedBox(height: AppSpacing.md + 4),
                      _RecapSectionHeader(
                        icon: Icons.timeline_rounded,
                        label: 'CORE MEMORIES',
                        color: AppColors.lime,
                        trailing: '${visibleEntries.length} LOGGED',
                      ),
                      if (analytics.gameMix.length >= 2) ...[
                        const SizedBox(height: AppSpacing.sm),
                        _GameFilterStrip(
                          slices: analytics.gameMix,
                          totalCount: entries.length,
                          selected: effectiveFilter,
                          onSelect: (id) {
                            AppFeedbackScope.maybeRead(context)?.playSelect();
                            setState(() => _activeFilter = id);
                          },
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm + 4),
                      for (var i = 0; i < visibleEntries.length; i++)
                        _TimelineEntryRow(
                          entry: visibleEntries[i],
                          isLast: i + 1 == visibleEntries.length,
                        ),
                      const SizedBox(height: AppSpacing.sm),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs + 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.obsidian.withValues(alpha: 0.58),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.10),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.verified_user_outlined,
                                size: 14,
                                color: AppColors.arcadeMint,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Saved locally only · Secret words & private ballots stay sealed.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppColors.mutedCream,
                                        fontSize: 11,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        bottomNavigationBar: recap.isEmpty
            ? null
            : DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.obsidian.withValues(alpha: 0.86),
                  border: Border(
                    top: BorderSide(
                      color: AppColors.lime.withValues(alpha: 0.42),
                    ),
                  ),
                ),
                child: SafeArea(
                  child: ContentWidth(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screen,
                        AppSpacing.sm + 2,
                        AppSpacing.screen,
                        AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: ArcadeButton(
                              buttonKey: const Key('dock-story-card-button'),
                              label: 'STORY CARD',
                              icon: Icons.auto_awesome_motion_rounded,
                              tone: ArcadeTone.coral,
                              height: 54,
                              onPressed: () => showNightStoryShareSheet(
                                context,
                                entries: entries,
                                analytics: analytics,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm + 2),
                          Expanded(
                            child: ArcadeButton(
                              buttonKey: const Key('copy-night-recap-button'),
                              label: 'COPY RECAP',
                              icon: Icons.copy_rounded,
                              tone: ArcadeTone.lime,
                              height: 54,
                              onPressed: () => _copySummary(context, recap),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _WrappedHeroPoster extends StatelessWidget {
  const _WrappedHeroPoster({required this.recap, required this.analytics});

  final NightRecapController recap;
  final NightRecapAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ArcadeSurface(
          accentColor: AppColors.lime,
          borderWidth: 2.1,
          glowAlpha: 0.34,
          radius: AppRadius.card + 8,
          gradientColors: const [
            Color(0xFF2B125C),
            Color(0xFF5D1A7D),
            Color(0xFF8C244E),
            Color(0xFF170C29),
          ],
          padding: EdgeInsets.zero,
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _WrappedPosterPainter()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: StickerStamp(
                              label: "TONIGHT'S WRAPPED",
                              backgroundColor: AppColors.lime,
                              icon: Icons.auto_awesome_rounded,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.obsidian.withValues(alpha: 0.45),
                            border: Border.all(
                              color: AppColors.lime.withValues(alpha: 0.72),
                              width: 1.5,
                            ),
                          ),
                          child: const MascotFlaskImage(size: 46),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm + 4),
                    Text(
                      analytics.wrappedHeadline,
                      style: theme.textTheme.displayMedium?.copyWith(
                        color: AppColors.white,
                        fontSize: 27,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${recap.totalGamesPlayed} '
                      '${recap.totalGamesPlayed == 1 ? 'game' : 'games'} · '
                      '${recap.totalRoundsPlayed} '
                      '${recap.totalRoundsPlayed == 1 ? 'round' : 'rounds'}',
                      key: const Key('night-recap-totals'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.lime,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${AppConfig.appName} — ${AppConfig.tagline}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.warmCream.withValues(alpha: 0.84),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: _WrappedStatTile(
                            value: recap.totalGamesPlayed.toString().padLeft(
                              2,
                              '0',
                            ),
                            label: recap.totalGamesPlayed == 1
                                ? 'GAME'
                                : 'GAMES',
                            color: AppColors.lime,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _WrappedStatTile(
                            value: recap.totalRoundsPlayed.toString().padLeft(
                              2,
                              '0',
                            ),
                            label: recap.totalRoundsPlayed == 1
                                ? 'ROUND'
                                : 'ROUNDS',
                            color: AppColors.coral,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _WrappedStatTile(
                            value: analytics.crew.length.toString().padLeft(
                              2,
                              '0',
                            ),
                            label: 'CREW',
                            color: AppColors.arcadeMint,
                          ),
                        ),
                      ],
                    ),
                    if (analytics.gameMix.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: SizedBox(
                          height: 7,
                          child: Row(
                            children: [
                              for (
                                var i = 0;
                                i < analytics.gameMix.length;
                                i++
                              ) ...[
                                Expanded(
                                  flex: analytics.gameMix[i].sessions,
                                  child: SizedBox.expand(
                                    child: ColoredBox(
                                      color: analytics.gameMix[i].gameId.accent,
                                    ),
                                  ),
                                ),
                                if (i + 1 < analytics.gameMix.length)
                                  const SizedBox(width: 2),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs + 3,
                        runSpacing: AppSpacing.xs + 2,
                        children: [
                          for (final slice in analytics.gameMix)
                            _MiniCountPill(
                              icon: _recapGameIcon(slice.gameId),
                              label: '${slice.title}: ${slice.sessions}',
                              color: slice.gameId.accent,
                            ),
                        ],
                      ),
                    ],
                    if (analytics.crew.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'TONIGHT’S CREW',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.warmCream.withValues(alpha: 0.72),
                          fontSize: 9,
                          letterSpacing: 1.0,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final name in analytics.crew)
                            Container(
                              padding: const EdgeInsets.fromLTRB(4, 3, 9, 3),
                              decoration: BoxDecoration(
                                color: AppColors.obsidian.withValues(
                                  alpha: 0.56,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.16),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PlayerAvatar(
                                    nickname: name,
                                    avatarIndex: analytics.avatarIndexFor(name),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    name,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: AppColors.warmCream,
                                      fontSize: 10.8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: CelebrationBurstOverlay(
            burstKey:
                'night-recap-${recap.totalGamesPlayed}-${recap.totalRoundsPlayed}',
          ),
        ),
      ],
    );
  }
}

class _WrappedPosterPainter extends CustomPainter {
  const _WrappedPosterPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final beam = Path()
      ..moveTo(size.width * 0.78, -10)
      ..lineTo(size.width + 20, 0)
      ..lineTo(size.width * 0.44, size.height)
      ..lineTo(size.width * 0.08, size.height)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppColors.lime.withValues(alpha: 0.16), Colors.transparent],
        ).createShader(Offset.zero & size),
    );
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.06);
    for (double y = 14; y < size.height; y += 22) {
      for (double x = 14; x < size.width; x += 22) {
        canvas.drawCircle(Offset(x, y), 0.9, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StoryCardLaunchBanner extends StatelessWidget {
  const _StoryCardLaunchBanner({required this.analytics, required this.onTap});

  final NightRecapAnalytics analytics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: 'Preview and save 9 by 16 Instagram Story share card',
      child: TactilePress(
        child: ArcadeSurface(
          accentColor: AppColors.coral,
          borderWidth: 1.6,
          glowAlpha: 0.22,
          gradientColors: const [
            Color(0xFF391538),
            Color(0xFF211238),
            Color(0xFF130B24),
          ],
          padding: EdgeInsets.zero,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('open-story-card-button'),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    // Tilted mini portrait card thumbnail teaser.
                    Transform.rotate(
                      angle: -0.06,
                      child: Container(
                        width: 44,
                        height: 68,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.electricPurple,
                              AppColors.flaskMagenta,
                              AppColors.coral,
                            ],
                          ),
                          border: Border.all(color: AppColors.lime, width: 1.4),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.coral.withValues(alpha: 0.36),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const MascotFlaskImage(size: 18),
                            Text(
                              '${analytics.totalRounds}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: AppColors.lime,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                height: 1,
                              ),
                            ),
                            Container(
                              height: 3,
                              width: 24,
                              decoration: BoxDecoration(
                                color: AppColors.warmCream.withValues(
                                  alpha: 0.8,
                                ),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'INSTAGRAM STORY · 9:16',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.coral,
                              fontSize: 9.4,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.9,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Preview & export Story card',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '3 neon themes · zero secret words or ballots.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.mutedCream,
                              fontSize: 11.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.coral,
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: AppColors.obsidian,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecapSectionHeader extends StatelessWidget {
  const _RecapSectionHeader({
    required this.icon,
    required this.label,
    required this.color,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final Color color;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.subtleCream,
                fontSize: 9.2,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                fontFeatures: AppTextStyles.tabularFigures,
              ),
            ),
        ],
      ),
    );
  }
}

class _PlayerAchievementTile extends StatelessWidget {
  const _PlayerAchievementTile({required this.rank, required this.summary});

  final int rank;
  final PlayerAchievementSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLeader = rank == 1;
    final accent = isLeader ? AppColors.warmAmber : AppColors.electricPurple;

    return ArcadeSurface(
      accentColor: accent,
      borderWidth: isLeader ? 1.6 : 1.1,
      glowAlpha: isLeader ? 0.18 : 0.06,
      gradientColors: isLeader
          ? const [Color(0xFF36241C), Color(0xFF1A132D)]
          : const [Color(0xFF211837), Color(0xFF130E23)],
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 4,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '#$rank',
              style: theme.textTheme.labelMedium?.copyWith(
                color: isLeader ? AppColors.warmAmber : AppColors.subtleCream,
                fontWeight: FontWeight.w900,
                fontFeatures: AppTextStyles.tabularFigures,
              ),
            ),
          ),
          PlayerAvatar(
            nickname: summary.nickname,
            avatarIndex: summary.avatarSeed,
            size: 38,
            highlighted: isLeader,
          ),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  summary.awardTitles.join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.mutedCream,
                    fontSize: 11.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: accent.withValues(alpha: 0.68)),
            ),
            child: Text(
              '${summary.awardCount} ${summary.awardCount == 1 ? 'award' : 'awards'}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: isLeader ? AppColors.warmAmber : AppColors.warmCream,
                fontSize: 9.8,
                fontWeight: FontWeight.w900,
                fontFeatures: AppTextStyles.tabularFigures,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GameAwardShelfCard extends StatelessWidget {
  const _GameAwardShelfCard({required this.award, required this.analytics});

  final RecapAwardMoment award;
  final NightRecapAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = award.gameId.accent;
    final gameTitle = gameById(award.gameId).title;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md - 2,
        vertical: AppSpacing.sm + 3,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            accent.withValues(alpha: 0.16),
            AppColors.surfacePurple.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.button + 2),
        border: Border.all(color: accent.withValues(alpha: 0.52)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.2),
              border: Border.all(color: accent.withValues(alpha: 0.85)),
            ),
            child: Icon(_recapGameIcon(award.gameId), size: 19, color: accent),
          ),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gameTitle.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accent,
                    fontSize: 9.0,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.85,
                  ),
                ),
                Text(
                  award.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  award.recipients.join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.mutedCream,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          PlayerAvatar(
            nickname: award.recipients.first,
            avatarIndex: analytics.avatarIndexFor(award.recipients.first),
            size: 30,
            highlighted: true,
          ),
        ],
      ),
    );
  }
}

class _GameFilterStrip extends StatelessWidget {
  const _GameFilterStrip({
    required this.slices,
    required this.totalCount,
    required this.selected,
    required this.onSelect,
  });

  final List<GameMixSlice> slices;
  final int totalCount;
  final GameId? selected;
  final ValueChanged<GameId?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterPill(
            buttonKey: const Key('recap-filter-all'),
            label: 'All ($totalCount)',
            accent: AppColors.lime,
            selected: selected == null,
            onTap: () => onSelect(null),
          ),
          for (final slice in slices) ...[
            const SizedBox(width: AppSpacing.xs + 3),
            _FilterPill(
              buttonKey: Key('recap-filter-${slice.gameId.name}'),
              label: '${slice.title} (${slice.sessions})',
              accent: slice.gameId.accent,
              selected: selected == slice.gameId,
              onTap: () => onSelect(slice.gameId),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.buttonKey,
    required this.label,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final Key buttonKey;
  final String label;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = accent.computeLuminance() > 0.36
        ? AppColors.obsidian
        : AppColors.white;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.effectiveDuration(context, AppMotion.fast),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
          decoration: BoxDecoration(
            color: selected
                ? accent
                : AppColors.obsidian.withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected ? accent : AppColors.outlineBright,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: selected ? fg : AppColors.mutedCream,
              fontWeight: FontWeight.w800,
              fontSize: 10.8,
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelineEntryRow extends StatelessWidget {
  const _TimelineEntryRow({required this.entry, required this.isLast});

  final GameRecapEntry entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final accent = entry.gameId.accent;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                const SizedBox(height: 18),
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent,
                    border: Border.all(color: AppColors.obsidian, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.65),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppColors.outlineDark.withValues(alpha: 0.85),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs + 3),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.sm + 4),
              child: _RecapEntryCard(entry: entry),
            ),
          ),
        ],
      ),
    );
  }
}

class _WrappedStatTile extends StatelessWidget {
  const _WrappedStatTile({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 4),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.60),
        borderRadius: BorderRadius.circular(AppRadius.button + 2),
        border: Border.all(color: color.withValues(alpha: 0.36)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: color,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              fontFeatures: AppTextStyles.tabularFigures,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.warmCream.withValues(alpha: 0.86),
              fontSize: 9.2,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniCountPill extends StatelessWidget {
  const _MiniCountPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.64),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.78)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.warmCream,
              fontSize: 10.4,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecapEntryCard extends StatelessWidget {
  const _RecapEntryCard({required this.entry});

  final GameRecapEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final game = gameById(entry.gameId);
    final accent = entry.gameId.accent;
    final safeHighlight = sanitizeRecapHighlight(entry);

    return ArcadeSurface(
      accentColor: accent,
      borderWidth: 1.35,
      leftRailColor: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GameEmblem(gameId: entry.gameId, size: 40),
              const SizedBox(width: AppSpacing.sm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 2,
                        children: [
                          Text(
                            '${game.title.toUpperCase()} · '
                            '${entry.isCompanionMode ? 'WI-FI' : 'PASS THE PHONE'}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: accent,
                              fontSize: 9.2,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                          Text(
                            formatRecapClock(entry.playedAt),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.subtleCream,
                              fontSize: 9.4,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTextStyles.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      entry.headline,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            safeHighlight,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontSize: 12.8,
              height: 1.36,
            ),
          ),
          if (entry.awardTitle != null && entry.awardRecipients.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 3,
                vertical: 4.5,
              ),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: accent.withValues(alpha: 0.56)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.emoji_events_rounded, size: 13.5, color: accent),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      '${entry.awardTitle}: ${entry.awardRecipients.join(', ')}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.warmCream,
                        fontSize: 11.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

IconData _recapGameIcon(GameId id) => switch (id) {
  GameId.whosThat => Icons.campaign_rounded,
  GameId.dareRoulette => Icons.local_fire_department_rounded,
  GameId.impostor => Icons.shield_rounded,
};

int _achievementRank(List<PlayerAchievementSummary> list, int index) {
  var rank = index + 1;
  while (rank > 1 && list[rank - 1].awardCount == list[rank - 2].awardCount) {
    rank--;
  }
  return rank;
}
