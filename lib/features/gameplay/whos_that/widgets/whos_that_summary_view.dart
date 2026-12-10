import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/celebration_burst_overlay.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/shared_trophy_card.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../domain/models/prompts.dart';
import '../../../../domain/models/whos_that_models.dart';
import 'studio_show_stage.dart';

/// Awards-night grand finale summary showcasing a twin-spotlight top-3 studio
/// podium, data-backed trophy cards, cumulative vote scoreboard, and episode
/// round-highlight recap cards.
class WhosThatSummaryView extends StatelessWidget {
  const WhosThatSummaryView({
    super.key,
    required this.summary,
    required this.playerCount,
  });

  final WhosThatGameSummary summary;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topVotes = summary.standings.isEmpty
        ? 0
        : summary.standings.first.votes;
    final topIds = topVotes == 0
        ? const <String>{}
        : summary.standings
              .where((t) => t.votes == topVotes)
              .map((t) => t.player.id)
              .toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            ArcadeSurface(
              accentColor: studioGoldBright,
              borderWidth: 2.2,
              glowAlpha: 0.34,
              radius: AppRadius.card + 8,
              padding: EdgeInsets.zero,
              gradientColors: const [
                Color(0xFF45218E),
                Color(0xFF6B228F),
                Color(0xFF1A0C3A),
              ],
              child: CustomPaint(
                painter: const StudioSpotlightsPainter(
                  leftBeamColor: AppColors.coral,
                  rightBeamColor: AppColors.lime,
                  beamAlpha: 0.28,
                  showMarqueeBulbs: true,
                  bulbCountHorizontal: 9,
                  bulbCountVertical: 5,
                  showCornerBrackets: false,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg + 2,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StickerStamp(
                        label: "THAT'S A WRAP",
                        backgroundColor: AppColors.lime,
                        icon: Icons.auto_awesome_rounded,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '${summary.completedRounds} rounds · ${summary.totalVotesCast} secret votes',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                      if (summary.unanimousRounds > 0 ||
                          summary.tiedRounds > 0) ...[
                        const SizedBox(height: AppSpacing.sm + 2),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          children: [
                            if (summary.unanimousRounds > 0)
                              _StatPill(
                                icon: Icons.bolt_rounded,
                                label:
                                    '${summary.unanimousRounds} unanimous sweep${summary.unanimousRounds == 1 ? '' : 's'}',
                                accent: AppColors.coral,
                              ),
                            if (summary.tiedRounds > 0)
                              _StatPill(
                                icon: Icons.flash_on_rounded,
                                label:
                                    '${summary.tiedRounds} split tie${summary.tiedRounds == 1 ? '' : 's'}',
                                accent: AppColors.lime,
                              ),
                          ],
                        ),
                      ],
                      if (summary.standings.length >= 3 && topVotes > 0) ...[
                        const SizedBox(height: AppSpacing.lg + 4),
                        _StandingsPodium(
                          topThree: summary.standings.take(3).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: CelebrationBurstOverlay(
                burstKey: 'whos-that-summary',
                particleCount: 28,
              ),
            ),
          ],
        ),

        if (summary.awards.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text('Night awards', style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.sm + 3),
          for (final (i, award) in summary.awards.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
              child: SharedTrophyCard(
                title: award.title,
                recipientNames: award.recipientNames,
                subtitle: award.subtitle,
                recipients: award.recipients,
                accentColor: i.isEven ? AppColors.lime : AppColors.coral,
              ),
            ),
        ],

        const SizedBox(height: AppSpacing.md),
        Text('Total votes received', style: theme.textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.sm + 3),
        StudioVoteScoreboard(
          tallies: summary.standings,
          maxPossibleVotes: playerCount * summary.completedRounds,
          highlightedPlayerIds: topIds,
          headerLabel: 'FINAL STANDINGS',
        ),

        if (summary.history.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text('Round highlights', style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.sm + 3),
          for (final round in summary.history)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
              child: _RoundHighlightCard(round: round),
            ),
        ],
      ],
    );
  }
}

class _StandingsPodium extends StatelessWidget {
  const _StandingsPodium({required this.topThree});

  final List<PlayerVoteTally> topThree;

  @override
  Widget build(BuildContext context) {
    // Visual order: #2 (left), #1 (center tall crowned), #3 (right).
    final slots = [
      (topThree[1], '#2', 52.0, const Color(0xFFB394FF), 46.0),
      (topThree[0], '#1', 74.0, AppColors.lime, 58.0),
      (topThree[2], '#3', 42.0, AppColors.coral, 44.0),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, slot) in slots.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.all(i == 1 ? 2.8 : 2.0),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: slot.$4,
                          width: i == 1 ? 2.4 : 1.5,
                        ),
                        boxShadow: i == 1
                            ? [
                                BoxShadow(
                                  color: AppColors.lime.withValues(alpha: 0.55),
                                  blurRadius: 18,
                                ),
                              ]
                            : null,
                      ),
                      child: PlayerAvatar(
                        nickname: slot.$1.player.nickname,
                        avatarIndex: slot.$1.player.avatarIndex,
                        size: slot.$5,
                        highlighted: i == 1,
                      ),
                    ),
                    if (i == 1)
                      Positioned(
                        top: -11,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: studioGoldBright,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: AppColors.obsidian,
                              width: 1.4,
                            ),
                          ),
                          child: const Icon(
                            Icons.workspace_premium_rounded,
                            size: 13,
                            color: AppColors.obsidian,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  slot.$1.player.nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: slot.$3,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.sm + 4),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        slot.$4.withValues(alpha: i == 1 ? 0.34 : 0.20),
                        const Color(0xCC0D071E),
                      ],
                    ),
                    border: Border.all(
                      color: slot.$4.withValues(alpha: 0.86),
                      width: i == 1 ? 2.0 : 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        slot.$2,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: slot.$4,
                          fontSize: i == 1 ? 13 : 11,
                          fontFeatures: AppTextStyles.tabularFigures,
                        ),
                      ),
                      Text(
                        '${slot.$1.votes}v',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.warmCream.withValues(alpha: 0.85),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTextStyles.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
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
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 3,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: accent.withValues(alpha: 0.78)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: accent),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.warmCream,
              fontWeight: FontWeight.w800,
              fontSize: 11.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundHighlightCard extends StatelessWidget {
  const _RoundHighlightCard({required this.round});

  final WhosThatRoundResult round;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final winnerLabel = round.winners.map((p) => p.nickname).join(' & ');

    return ArcadeSurface(
      leftRailColor: round.isTie ? AppColors.coral : AppColors.lime,
      showBottomLedge: false,
      gradientColors: const [Color(0xE0211246), Color(0xEB120929)],
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.obsidian.withValues(alpha: 0.66),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: studioGoldBright.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  'ROUND ${round.roundNumber}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: studioGoldBright,
                    fontSize: 9.4,
                  ),
                ),
              ),
              if (round.isUnanimous)
                const Text(
                  'UNANIMOUS',
                  style: TextStyle(
                    fontFamily: 'Rubik',
                    fontSize: 9.4,
                    color: AppColors.coral,
                    fontVariations: [FontVariation.weight(800)],
                  ),
                )
              else if (round.isTie)
                const Text(
                  'SPLIT JURY',
                  style: TextStyle(
                    fontFamily: 'Rubik',
                    fontSize: 9.4,
                    color: AppColors.coral,
                    fontVariations: [FontVariation.weight(800)],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs + 3),
          Text(
            round.prompt.text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.white,
              height: 1.32,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final (i, w) in round.winners.take(3).indexed)
                Transform.translate(
                  offset: Offset(-6.0 * i, 0),
                  child: PlayerAvatar(
                    nickname: w.nickname,
                    avatarIndex: w.avatarIndex,
                    size: 24,
                    highlighted: true,
                  ),
                ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  round.isTie ? 'Tied: $winnerLabel' : 'Picked: $winnerLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.lime,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (round.reaction != null || round.defenseVerdict != null) ...[
            const SizedBox(height: AppSpacing.xs + 3),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (round.reaction != null)
                  _MiniBadge(
                    icon: whosThatReactionIcon(round.reaction!),
                    label: round.reaction!.label,
                    accent: whosThatReactionAccent(round.reaction!),
                  ),
                if (round.defenseVerdict != null)
                  _MiniBadge(
                    icon: whosThatVerdictIcon(round.defenseVerdict!),
                    label: round.defenseVerdict!.label,
                    accent: whosThatVerdictAccent(round.defenseVerdict!),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: accent.withValues(alpha: 0.60)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: accent),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.warmCream, fontSize: 8.8),
          ),
        ],
      ),
    );
  }
}
