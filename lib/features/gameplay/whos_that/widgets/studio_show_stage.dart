import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/models/party_mood.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/prompts.dart';
import '../../../../domain/models/whos_that_models.dart';
import '../../../lobby/widgets/mood_option_card.dart';

/// Shared gold trim tone echoing classic live TV game-show brass bezels.
const Color studioGoldBright = Color(0xFFF6DE9E);
const Color studioGoldMid = Color(0xFFCFA556);

/// Crisp cross-platform vector glyph representing a [WhosThatReaction].
IconData whosThatReactionIcon(WhosThatReaction reaction) => switch (reaction) {
  WhosThatReaction.soTrue => Icons.sentiment_very_satisfied_rounded,
  WhosThatReaction.absolutelyNot => Icons.front_hand_rounded,
  WhosThatReaction.iconic => Icons.local_fire_department_rounded,
  WhosThatReaction.weKnewIt => Icons.visibility_rounded,
};

/// Accent swatch mapped to each [WhosThatReaction].
Color whosThatReactionAccent(WhosThatReaction reaction) => switch (reaction) {
  WhosThatReaction.soTrue => AppColors.lime,
  WhosThatReaction.absolutelyNot => AppColors.coral,
  WhosThatReaction.iconic => const Color(0xFFFFA84C),
  WhosThatReaction.weKnewIt => const Color(0xFF66E6FF),
};

/// Crisp cross-platform vector glyph representing a [WhosThatDefenseVerdict].
IconData whosThatVerdictIcon(WhosThatDefenseVerdict verdict) =>
    switch (verdict) {
      WhosThatDefenseVerdict.forgiven => Icons.verified_rounded,
      WhosThatDefenseVerdict.guilty => Icons.gavel_rounded,
      WhosThatDefenseVerdict.ownedIt => Icons.workspace_premium_rounded,
    };

/// Accent swatch mapped to each [WhosThatDefenseVerdict].
Color whosThatVerdictAccent(WhosThatDefenseVerdict verdict) =>
    switch (verdict) {
      WhosThatDefenseVerdict.forgiven => AppColors.arcadeMint,
      WhosThatDefenseVerdict.guilty => AppColors.coral,
      WhosThatDefenseVerdict.ownedIt => AppColors.lime,
    };

/// Broadcast-style top HUD showing live status dot, `Round X of Y`, high-contrast
/// active mood badge, and segmented glowing studio episode steps.
class StudioShowHeader extends StatelessWidget {
  const StudioShowHeader({
    super.key,
    required this.currentRound,
    required this.totalRounds,
    required this.mood,
  });

  final int currentRound;
  final int totalRounds;
  final PartyMood mood;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = mood.accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs + 2,
          runSpacing: AppSpacing.xs,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs + 2,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.coral.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: AppColors.coral.withValues(alpha: 0.85),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6.5,
                        height: 6.5,
                        decoration: BoxDecoration(
                          color: AppColors.coral,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.coral.withValues(alpha: 0.9),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'ON AIR',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.white,
                          fontSize: 9.4,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xCC1B1038),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: studioGoldBright.withValues(alpha: 0.56),
                    ),
                  ),
                  child: Text(
                    'Round $currentRound of $totalRounds',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      fontFeatures: AppTextStyles.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    accent.withValues(alpha: 0.42),
                    accent.withValues(alpha: 0.22),
                  ],
                ),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: accent, width: 1.25),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.28),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(mood.icon, size: 13, color: AppColors.white),
                  const SizedBox(width: 5),
                  Text(
                    '${mood.label} vibe',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (var r = 1; r <= totalRounds; r++) ...[
              if (r > 1) const SizedBox(width: 5),
              Expanded(
                child: AnimatedContainer(
                  duration: AppMotion.effectiveDuration(
                    context,
                    AppMotion.fast,
                  ),
                  height: 5.5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    gradient: r == currentRound
                        ? const LinearGradient(
                            colors: [AppColors.coral, AppColors.lime],
                          )
                        : null,
                    color: r < currentRound
                        ? AppColors.lime
                        : (r > currentRound
                              ? Colors.white.withValues(alpha: 0.14)
                              : null),
                    boxShadow: r == currentRound
                        ? [
                            BoxShadow(
                              color: AppColors.lime.withValues(alpha: 0.55),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Paints soft volumetric crossed studio searchlight beams, delicate LED
/// horizontal broadcast scanlines, optional corner studio viewfinder brackets,
/// and optional glowing marquee perimeter stage bulbs inside a stage card.
class StudioSpotlightsPainter extends CustomPainter {
  const StudioSpotlightsPainter({
    this.leftBeamColor = AppColors.electricPurple,
    this.rightBeamColor = AppColors.lime,
    this.sweepProgress = 1.0,
    this.beamAlpha = 0.24,
    this.showMarqueeBulbs = false,
    this.bulbCountHorizontal = 9,
    this.bulbCountVertical = 6,
    this.showScanlines = true,
    this.showCornerBrackets = true,
    this.centerOverheadOnly = false,
  });

  final Color leftBeamColor;
  final Color rightBeamColor;
  final double sweepProgress;
  final double beamAlpha;
  final bool showMarqueeBulbs;
  final int bulbCountHorizontal;
  final int bulbCountVertical;
  final bool showScanlines;
  final bool showCornerBrackets;
  final bool centerOverheadOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final p = sweepProgress.clamp(0.0, 1.0);
    final spread = 0.16 + 0.84 * p;

    if (centerOverheadOnly) {
      final cx = size.width * 0.5;
      final topHalf = size.width * 0.09;
      final bottomHalf = size.width * (0.42 * spread + 0.12);
      final cone = Path()
        ..moveTo(cx - topHalf, 0)
        ..lineTo(cx + topHalf, 0)
        ..lineTo(cx + bottomHalf, size.height)
        ..lineTo(cx - bottomHalf, size.height)
        ..close();
      canvas.drawPath(
        cone,
        Paint()
          ..blendMode = BlendMode.screen
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22)
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              leftBeamColor.withValues(alpha: beamAlpha * 1.25),
              rightBeamColor.withValues(alpha: beamAlpha * 0.52),
              leftBeamColor.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.54, 1.0],
          ).createShader(rect),
      );
    } else {
      // Left diagonal searchlight sweeping inward from upper-left rig.
      final leftTargetX = size.width * (0.28 + 0.54 * spread);
      final leftCone = Path()
        ..moveTo(size.width * 0.06, -8)
        ..lineTo(size.width * 0.22, -8)
        ..lineTo(leftTargetX + size.width * 0.22, size.height + 8)
        ..lineTo(leftTargetX - size.width * 0.28, size.height + 8)
        ..close();
      canvas.drawPath(
        leftCone,
        Paint()
          ..blendMode = BlendMode.screen
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20)
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              leftBeamColor.withValues(alpha: beamAlpha),
              leftBeamColor.withValues(alpha: beamAlpha * 0.36),
              leftBeamColor.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.56, 1.0],
          ).createShader(rect),
      );

      // Right diagonal searchlight crossing from upper-right truss.
      final rightTargetX = size.width * (0.72 - 0.54 * spread);
      final rightCone = Path()
        ..moveTo(size.width * 0.78, -8)
        ..lineTo(size.width * 0.94, -8)
        ..lineTo(rightTargetX + size.width * 0.28, size.height + 8)
        ..lineTo(rightTargetX - size.width * 0.22, size.height + 8)
        ..close();
      canvas.drawPath(
        rightCone,
        Paint()
          ..blendMode = BlendMode.screen
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20)
          ..shader = LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              rightBeamColor.withValues(alpha: beamAlpha * 0.92),
              rightBeamColor.withValues(alpha: beamAlpha * 0.32),
              rightBeamColor.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.56, 1.0],
          ).createShader(rect),
      );
    }

    // Subtle LED studio wall scanlines for broadcast depth without visual noise.
    if (showScanlines) {
      final scanPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.028)
        ..strokeWidth = 1;
      for (var y = 6.0; y < size.height; y += 6.0) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), scanPaint);
      }
    }

    // Subtle illuminated broadcast framing corner ticks.
    if (showCornerBrackets) {
      const m = 13.0;
      const len = 14.0;
      final bp = Paint()
        ..color = studioGoldBright.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(
        Path()
          ..moveTo(m, m + len)
          ..lineTo(m, m)
          ..lineTo(m + len, m)
          ..moveTo(size.width - m - len, m)
          ..lineTo(size.width - m, m)
          ..lineTo(size.width - m, m + len)
          ..moveTo(m, size.height - m - len)
          ..lineTo(m, size.height - m)
          ..lineTo(m + len, size.height - m)
          ..moveTo(size.width - m - len, size.height - m)
          ..lineTo(size.width - m, size.height - m)
          ..lineTo(size.width - m, size.height - m - len),
        bp,
      );
    }

    // Warm incandescent & Neon Lime marquee chase pips recessed along the edges.
    if (showMarqueeBulbs) {
      void drawBulb(Offset pos, int idx) {
        final warm = idx.isEven;
        final color = warm ? studioGoldBright : rightBeamColor;
        canvas.drawCircle(
          pos,
          5.2,
          Paint()
            ..color = color.withValues(alpha: 0.28)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
        canvas.drawCircle(pos, 2.2, Paint()..color = color);
        canvas.drawCircle(
          pos,
          0.95,
          Paint()..color = Colors.white.withValues(alpha: 0.9),
        );
      }

      const inset = 6.5;
      var index = 0;
      for (var i = 0; i < bulbCountHorizontal; i++) {
        final fx = 0.08 + 0.84 * (i / math.max(1, bulbCountHorizontal - 1));
        drawBulb(Offset(size.width * fx, inset), index++);
        drawBulb(Offset(size.width * fx, size.height - inset), index++);
      }
      for (var i = 1; i < bulbCountVertical - 1; i++) {
        final fy = 0.12 + 0.76 * (i / math.max(1, bulbCountVertical - 1));
        drawBulb(Offset(inset, size.height * fy), index++);
        drawBulb(Offset(size.width - inset, size.height * fy), index++);
      }
    }
  }

  @override
  bool shouldRepaint(covariant StudioSpotlightsPainter oldDelegate) =>
      oldDelegate.leftBeamColor != leftBeamColor ||
      oldDelegate.rightBeamColor != rightBeamColor ||
      oldDelegate.sweepProgress != sweepProgress ||
      oldDelegate.beamAlpha != beamAlpha ||
      oldDelegate.showMarqueeBulbs != showMarqueeBulbs ||
      oldDelegate.centerOverheadOnly != centerOverheadOnly;
}

/// Compact glowing elliptical 3D-perspective stage floor pad placed directly
/// beneath a spotlighted player's avatar (reveal & hot-seat defence).
class StudioSpotlightPedestal extends StatelessWidget {
  const StudioSpotlightPedestal({
    super.key,
    required this.child,
    this.glowColor = AppColors.lime,
    this.width = 136,
  });

  final Widget child;
  final Color glowColor;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        Transform.translate(
          offset: const Offset(0, -6),
          child: SizedBox(
            width: width,
            height: 22,
            child: CustomPaint(painter: _PedestalDiscPainter(color: glowColor)),
          ),
        ),
      ],
    );
  }
}

class _PedestalDiscPainter extends CustomPainter {
  const _PedestalDiscPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Offset.zero & size;
    canvas.drawOval(
      outer,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.44),
            color.withValues(alpha: 0.14),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.62, 1.0],
        ).createShader(outer),
    );
    final ring = outer.deflate(4);
    canvas.drawOval(
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = color.withValues(alpha: 0.78),
    );
    canvas.drawOval(
      ring.deflate(6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Colors.white.withValues(alpha: 0.42),
    );
  }

  @override
  bool shouldRepaint(covariant _PedestalDiscPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Sleek horizontal contestant strip perched beneath the question billboard so
/// every player (3–8) visually shares the game-show stage during discussion.
class StudioCastRail extends StatelessWidget {
  const StudioCastRail({super.key, required this.players});

  final List<Player> players;

  @override
  Widget build(BuildContext context) {
    if (players.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final compact = players.length >= 6;
    final avatarSize = compact ? 36.0 : 42.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm + 2,
        AppSpacing.sm + 2,
        AppSpacing.sm + 2,
        AppSpacing.sm + 4,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x9E261452), Color(0xCC140A2C)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: studioGoldBright.withValues(alpha: 0.28),
          width: 1.1,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.groups_rounded,
                size: 13,
                color: studioGoldBright.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  'TONIGHT\'S PANEL · ${players.length} ON STAGE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: studioGoldBright.withValues(alpha: 0.88),
                    fontSize: 9.6,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: compact ? 8 : 12,
            runSpacing: 8,
            children: [
              for (final player in players)
                SizedBox(
                  width: compact ? 50 : 58,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(1.8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: playerAvatarColor(player.avatarIndex)
                                .withValues(alpha: 0.8),
                            width: 1.4,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: playerAvatarColor(player.avatarIndex)
                                  .withValues(alpha: 0.30),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: PlayerAvatar(
                          nickname: player.nickname,
                          avatarIndex: player.avatarIndex,
                          size: avatarSize,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        player.nickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.warmCream,
                          fontSize: compact ? 10.0 : 10.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Game-show aggregated vote-meter scoreboard with staggered entrance curves
/// and luminous LED bar tracks. Displays ONLY totals — never voter mappings.
class StudioVoteScoreboard extends StatelessWidget {
  const StudioVoteScoreboard({
    super.key,
    required this.tallies,
    required this.maxPossibleVotes,
    this.highlightedPlayerIds = const {},
    this.headerLabel = 'OFFICIAL VOTE TALLY',
    this.revealProgress = 1.0,
  });

  final List<PlayerVoteTally> tallies;
  final int maxPossibleVotes;
  final Set<String> highlightedPlayerIds;
  final String headerLabel;

  /// Normalized staged progress in `[0, 1]` driving row stagger and meter fill.
  final double revealProgress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safeMax = maxPossibleVotes <= 0 ? 1 : maxPossibleVotes;

    return ArcadeSurface(
      accentColor: AppColors.electricPurple,
      borderWidth: 1.4,
      showBottomLedge: false,
      gradientColors: const [Color(0xE6221349), Color(0xF2120929)],
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm + 6,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.equalizer_rounded,
                size: 14,
                color: studioGoldBright,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  headerLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: studioGoldBright,
                    fontSize: 10,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
              Text(
                'ANONYMOUS',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 9.0,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          for (final (index, entry) in tallies.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.sm + 1),
            _StudioTallyRow(
              rank: _competitionRank(index),
              entry: entry,
              ratio: (entry.votes / safeMax).clamp(0.0, 1.0),
              highlighted: highlightedPlayerIds.contains(entry.player.id),
              rowProgress: _staggerSlice(revealProgress, index, tallies.length),
            ),
          ],
        ],
      ),
    );
  }

  int _competitionRank(int index) {
    var r = index;
    while (r > 0 && tallies[r - 1].votes == tallies[index].votes) {
      r--;
    }
    return r + 1;
  }

  double _staggerSlice(double progress, int index, int total) {
    if (progress >= 1.0 || total <= 1) return progress.clamp(0.0, 1.0);
    final step = 0.42 / math.max(1, total - 1);
    final start = index * step;
    final raw = ((progress - start) / 0.58).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(raw);
  }
}

class _StudioTallyRow extends StatelessWidget {
  const _StudioTallyRow({
    required this.rank,
    required this.entry,
    required this.ratio,
    required this.highlighted,
    required this.rowProgress,
  });

  final int rank;
  final PlayerVoteTally entry;
  final double ratio;
  final bool highlighted;
  final double rowProgress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final voteLabel = '${entry.votes} vote${entry.votes == 1 ? '' : 's'}';
    final animatedRatio = ratio * rowProgress;

    return Opacity(
      opacity: (0.25 + 0.75 * rowProgress).clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, (1.0 - rowProgress) * 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: highlighted
                ? AppColors.lime.withValues(alpha: 0.11)
                : AppColors.obsidian.withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(AppRadius.button + 2),
            border: Border.all(
              color: highlighted
                  ? AppColors.lime.withValues(alpha: 0.68)
                  : Colors.white.withValues(alpha: 0.08),
              width: highlighted ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 24,
                decoration: BoxDecoration(
                  color: highlighted
                      ? AppColors.lime
                      : Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(7),
                ),
                alignment: Alignment.center,
                child: Text(
                  '#$rank',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: highlighted
                        ? AppColors.obsidian
                        : scheme.onSurfaceVariant,
                    fontSize: 10.2,
                    fontFeatures: AppTextStyles.tabularFigures,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              PlayerAvatar(
                nickname: entry.player.nickname,
                avatarIndex: entry.player.avatarIndex,
                size: 34,
                highlighted: highlighted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.player.nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: highlighted
                                  ? AppColors.white
                                  : AppColors.warmCream,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          voteLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: highlighted
                                ? AppColors.lime
                                : scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.6,
                            fontFeatures: AppTextStyles.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: Container(
                        height: 8.5,
                        color: const Color(0xCC0A0518),
                        child: animatedRatio > 0
                            ? FractionallySizedBox(
                                widthFactor: animatedRatio,
                                alignment: Alignment.centerLeft,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.pill,
                                    ),
                                    gradient: LinearGradient(
                                      colors: highlighted
                                          ? const [
                                              AppColors.coral,
                                              AppColors.lime,
                                            ]
                                          : const [
                                              AppColors.electricPurple,
                                              AppColors.flaskMagenta,
                                            ],
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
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
