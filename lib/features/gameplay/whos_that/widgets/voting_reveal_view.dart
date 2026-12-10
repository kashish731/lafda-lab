import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/celebration_burst_overlay.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/whos_that_models.dart';
import 'studio_show_stage.dart';

/// Dramatic three-beat broadcast spotlight reveal for a *Who's That?* round:
/// 1. Crossed overhead volumetric searchlights sweep open behind the header.
/// 2. Winner pedestal (or `VS` split-jury clash for ties) slams into frame.
/// 3. Aggregated [StudioVoteScoreboard] bars stagger upward (never ballots).
class VotingRevealView extends StatefulWidget {
  const VotingRevealView({
    super.key,
    required this.result,
    required this.playerCount,
    required this.canStartDefense,
    required this.onStartDefense,
    required this.onSelectReaction,
    this.revealDuration = const Duration(milliseconds: 860),
  });

  final WhosThatRoundResult result;
  final int playerCount;
  final bool canStartDefense;
  final VoidCallback onStartDefense;
  final ValueChanged<WhosThatReaction> onSelectReaction;
  final Duration revealDuration;

  @override
  State<VotingRevealView> createState() => _VotingRevealViewState();
}

class _VotingRevealViewState extends State<VotingRevealView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.revealDuration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _playReveal();
    }
  }

  @override
  void didUpdateWidget(covariant VotingRevealView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result.roundNumber != widget.result.roundNumber) {
      _playReveal();
    }
  }

  void _playReveal() {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (reducedMotion || widget.revealDuration == Duration.zero) {
      _controller.value = 1.0;
    } else {
      _controller
        ..duration = widget.revealDuration
        ..forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final result = widget.result;
    final winnerNames = result.winners.map((p) => p.nickname).join(' & ');
    final winnerIds = result.winners.map((p) => p.id).toSet();
    final headline = result.isTie
        ? "IT'S A TIE: ${winnerNames.toUpperCase()}!"
        : "IT'S ${winnerNames.toUpperCase()}!";
    final topVotes = result.tallies.isEmpty ? 0 : result.tallies.first.votes;
    final sharePct = widget.playerCount > 0
        ? ((topVotes / widget.playerCount) * 100).round()
        : 0;
    final isTie = result.isTie;
    final heroAccent = isTie ? AppColors.coral : AppColors.lime;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final v = _controller.value;
        final beamT = Curves.easeOutCubic.transform((v / 0.42).clamp(0.0, 1.0));
        final heroT = Curves.easeOutBack.transform(
          ((v - 0.14) / 0.46).clamp(0.0, 1.0),
        );
        final heroOpacity = ((v - 0.10) / 0.28).clamp(0.0, 1.0);
        final tallyT = Curves.easeOutCubic.transform(
          ((v - 0.36) / 0.64).clamp(0.0, 1.0),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ArcadeSurface(
                  accentColor: heroAccent,
                  borderWidth: 2.2,
                  glowAlpha: 0.38,
                  radius: AppRadius.card + 8,
                  padding: EdgeInsets.zero,
                  gradientColors: isTie
                      ? const [
                          Color(0xFF4D1A4A),
                          Color(0xFF28124B),
                          Color(0xFF130829),
                        ]
                      : result.isUnanimous
                      ? const [
                          Color(0xFF4C1F52),
                          Color(0xFF2B135C),
                          Color(0xFF13092D),
                        ]
                      : const [
                          Color(0xFF3E2285),
                          Color(0xFF241254),
                          Color(0xFF12082D),
                        ],
                  child: CustomPaint(
                    painter: StudioSpotlightsPainter(
                      leftBeamColor: isTie
                          ? AppColors.coral
                          : (result.isUnanimous
                                ? AppColors.coral
                                : AppColors.electricPurple),
                      rightBeamColor: AppColors.lime,
                      sweepProgress: beamT,
                      beamAlpha: result.isUnanimous ? 0.42 : 0.36,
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
                        AppSpacing.md + 4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'THE GROUP HAS SPOKEN...',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: studioGoldBright,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              if (result.isUnanimous)
                                const StickerStamp(
                                  label: 'UNANIMOUS',
                                  backgroundColor: AppColors.coral,
                                  icon: Icons.bolt_rounded,
                                  fontSize: 9.5,
                                )
                              else if (isTie)
                                const StickerStamp(
                                  label: 'SPLIT JURY',
                                  backgroundColor: AppColors.coral,
                                  icon: Icons.flash_on_rounded,
                                  fontSize: 9.5,
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md + 2),
                          if (result.winners.isNotEmpty)
                            Opacity(
                              opacity: heroOpacity,
                              child: Transform.scale(
                                scale: 0.78 + 0.22 * heroT,
                                child: isTie
                                    ? _TieFaceOffStage(winners: result.winners)
                                    : _SoloWinnerStage(
                                        winner: result.winners.first,
                                        isUnanimous: result.isUnanimous,
                                      ),
                              ),
                            ),
                          const SizedBox(height: 6),
                          Opacity(
                            opacity: heroOpacity,
                            child: Transform.scale(
                              scale: (0.86 + 0.14 * heroT).clamp(0.8, 1.08),
                              child: Text(
                                headline,
                                key: const Key('whos-that-reveal-headline'),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.displayMedium?.copyWith(
                                  color: AppColors.lime,
                                  fontSize: isTie ? 24.5 : 29,
                                  height: 1.12,
                                  shadows: const [
                                    Shadow(
                                      color: Color(0xD9070411),
                                      offset: Offset(0, 3.5),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (topVotes > 0) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.obsidian.withValues(
                                  alpha: 0.66,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                border: Border.all(
                                  color: heroAccent.withValues(alpha: 0.72),
                                ),
                              ),
                              child: Text(
                                isTie
                                    ? 'Deadlock · $topVotes vote${topVotes == 1 ? '' : 's'} each'
                                    : '$topVotes of ${widget.playerCount} votes · $sharePct%',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.warmCream,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.4,
                                  fontFeatures: AppTextStyles.tabularFigures,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm + 2),
                          Text(
                            result.prompt.text,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.warmCream.withValues(
                                alpha: 0.88,
                              ),
                              height: 1.3,
                            ),
                          ),
                          if (isTie) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Settle the tie live — put them both on the stand!',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: studioGoldBright,
                                fontWeight: FontWeight.w700,
                                fontSize: 11.6,
                              ),
                            ),
                          ],
                          if (result.reaction != null ||
                              result.defenseVerdict != null) ...[
                            const SizedBox(height: AppSpacing.sm + 4),
                            Wrap(
                              spacing: AppSpacing.xs + 3,
                              runSpacing: AppSpacing.xs,
                              alignment: WrapAlignment.center,
                              children: [
                                if (result.reaction != null)
                                  _LockedResultPill(
                                    key: const Key('selected-reaction-badge'),
                                    icon: whosThatReactionIcon(
                                      result.reaction!,
                                    ),
                                    label: result.reaction!.label,
                                    accent: whosThatReactionAccent(
                                      result.reaction!,
                                    ),
                                  ),
                                if (result.defenseVerdict != null)
                                  _LockedResultPill(
                                    key: const Key('selected-verdict-badge'),
                                    icon: whosThatVerdictIcon(
                                      result.defenseVerdict!,
                                    ),
                                    label:
                                        'VERDICT: ${result.defenseVerdict!.label}',
                                    accent: whosThatVerdictAccent(
                                      result.defenseVerdict!,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CelebrationBurstOverlay(
                    burstKey:
                        'wt-r${result.roundNumber}-${result.winners.length}',
                    particleCount: result.isUnanimous ? 30 : 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md - 2),
            StudioVoteScoreboard(
              tallies: result.tallies,
              maxPossibleVotes: widget.playerCount,
              highlightedPlayerIds: winnerIds,
              revealProgress: tallyT,
            ),
            ?child,
          ],
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.canStartDefense) ...[
            const SizedBox(height: AppSpacing.md - 2),
            ArcadeSurface(
              accentColor: AppColors.coral,
              borderWidth: 1.8,
              glowAlpha: 0.24,
              gradientColors: const [
                Color(0xFF4B1638),
                Color(0xFF28103D),
                Color(0xFF160925),
              ],
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.coral.withValues(alpha: 0.22),
                          border: Border.all(
                            color: AppColors.coral,
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.mic_rounded,
                          color: AppColors.coral,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm + 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$winnerNames, care to explain yourself?',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'Optional 15-second hot seat + live jury verdict.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),
                  TactilePress(
                    child: OutlinedButton.icon(
                      key: const Key('defend-yourself-button'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                        backgroundColor: AppColors.coral.withValues(
                          alpha: 0.16,
                        ),
                        foregroundColor: AppColors.white,
                        side: const BorderSide(
                          color: AppColors.coral,
                          width: 1.6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppRadius.button + 3,
                          ),
                        ),
                      ),
                      onPressed: () {
                        AppFeedbackScope.maybeRead(context)?.playSelect();
                        widget.onStartDefense();
                      },
                      icon: const Icon(
                        Icons.record_voice_over_rounded,
                        size: 18,
                        color: AppColors.coral,
                      ),
                      label: const Text('DEFEND YOURSELF'),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md - 2),
          WhosThatReactionStrip(
            selectedReaction: result.reaction,
            onSelectReaction: widget.onSelectReaction,
          ),
        ],
      ),
    );
  }
}

class _SoloWinnerStage extends StatelessWidget {
  const _SoloWinnerStage({required this.winner, required this.isUnanimous});

  final Player winner;
  final bool isUnanimous;

  @override
  Widget build(BuildContext context) {
    final ringColor = isUnanimous ? studioGoldBright : AppColors.lime;
    return StudioSpotlightPedestal(
      glowColor: ringColor,
      width: 148,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(3.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ringColor, width: 2.8),
              boxShadow: [
                BoxShadow(
                  color: ringColor.withValues(alpha: 0.62),
                  blurRadius: 26,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: PlayerAvatar(
              nickname: winner.nickname,
              avatarIndex: winner.avatarIndex,
              size: 78,
              highlighted: true,
            ),
          ),
          if (isUnanimous)
            Positioned(
              top: -12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: studioGoldBright,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: AppColors.obsidian, width: 1.5),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  size: 14,
                  color: AppColors.obsidian,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TieFaceOffStage extends StatelessWidget {
  const _TieFaceOffStage({required this.winners});

  final List<Player> winners;

  @override
  Widget build(BuildContext context) {
    final compact = winners.length >= 3;
    final avatarSize = compact ? 52.0 : 66.0;
    final theme = Theme.of(context);

    return StudioSpotlightPedestal(
      glowColor: AppColors.coral,
      width: compact ? 228 : 196,
      child: Wrap(
        spacing: compact ? 6 : 10,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final (i, winner) in winners.indexed) ...[
            if (i > 0)
              Container(
                width: compact ? 24 : 30,
                height: compact ? 24 : 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppColors.coral, AppColors.lime],
                  ),
                  border: Border.all(color: AppColors.obsidian, width: 1.6),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.coral.withValues(alpha: 0.52),
                      blurRadius: 10,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  'VS',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.obsidian,
                    fontSize: compact ? 8.2 : 9.4,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.all(2.8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: i.isEven ? AppColors.coral : AppColors.lime,
                  width: 2.3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (i.isEven ? AppColors.coral : AppColors.lime)
                        .withValues(alpha: 0.48),
                    blurRadius: 18,
                  ),
                ],
              ),
              child: PlayerAvatar(
                nickname: winner.nickname,
                avatarIndex: winner.avatarIndex,
                size: avatarSize,
                highlighted: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LockedResultPill extends StatelessWidget {
  const _LockedResultPill({
    super.key,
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: accent, width: 1.25),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: accent),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: AppColors.white, fontSize: 9.8),
            ),
          ),
        ],
      ),
    );
  }
}

/// Optional 2×2 studio-audience reaction soundboard (locks once picked).
class WhosThatReactionStrip extends StatelessWidget {
  const WhosThatReactionStrip({
    super.key,
    required this.selectedReaction,
    required this.onSelectReaction,
  });

  final WhosThatReaction? selectedReaction;
  final ValueChanged<WhosThatReaction> onSelectReaction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const all = WhosThatReaction.values;

    return ArcadeSurface(
      showBottomLedge: false,
      gradientColors: const [Color(0xE0211246), Color(0xEB120929)],
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                selectedReaction == null
                    ? Icons.graphic_eq_rounded
                    : Icons.check_circle_rounded,
                size: 14,
                color: selectedReaction == null
                    ? studioGoldBright
                    : AppColors.lime,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  selectedReaction == null
                      ? 'GROUP REACTION (OPTIONAL)'
                      : 'GROUP REACTION LOCKED',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: selectedReaction == null
                        ? scheme.onSurfaceVariant
                        : AppColors.lime,
                    fontSize: 10,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          for (var i = 0; i < all.length; i += 2) ...[
            if (i > 0) const SizedBox(height: AppSpacing.xs + 4),
            Row(
              children: [
                Expanded(
                  child: _ReactionStudioPad(
                    key: Key('wt-reaction-${all[i].name}'),
                    reaction: all[i],
                    selected: selectedReaction == all[i],
                    locked: selectedReaction != null,
                    onTap: selectedReaction == null
                        ? () {
                            AppFeedbackScope.maybeRead(context)?.playSelect();
                            onSelectReaction(all[i]);
                          }
                        : null,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs + 4),
                if (i + 1 < all.length)
                  Expanded(
                    child: _ReactionStudioPad(
                      key: Key('wt-reaction-${all[i + 1].name}'),
                      reaction: all[i + 1],
                      selected: selectedReaction == all[i + 1],
                      locked: selectedReaction != null,
                      onTap: selectedReaction == null
                          ? () {
                              AppFeedbackScope.maybeRead(context)?.playSelect();
                              onSelectReaction(all[i + 1]);
                            }
                          : null,
                    ),
                  )
                else
                  const Spacer(),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReactionStudioPad extends StatelessWidget {
  const _ReactionStudioPad({
    super.key,
    required this.reaction,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final WhosThatReaction reaction;
  final bool selected;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = whosThatReactionAccent(reaction);
    final icon = whosThatReactionIcon(reaction);

    return AnimatedOpacity(
      duration: AppMotion.effectiveDuration(context, AppMotion.fast),
      opacity: locked && !selected ? 0.34 : 1.0,
      child: TactilePress(
        enabled: onTap != null,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.button + 3),
            child: AnimatedContainer(
              duration: AppMotion.effectiveDuration(context, AppMotion.fast),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
              decoration: BoxDecoration(
                gradient: selected
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          accent.withValues(alpha: 0.38),
                          AppColors.electricPurple.withValues(alpha: 0.55),
                        ],
                      )
                    : null,
                color: selected ? null : const Color(0xCC110824),
                borderRadius: BorderRadius.circular(AppRadius.button + 3),
                border: Border.all(
                  color: selected ? accent : accent.withValues(alpha: 0.30),
                  width: selected ? 1.8 : 1.0,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.34),
                          blurRadius: 12,
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: selected ? 0.28 : 0.16),
                    ),
                    child: Icon(
                      icon,
                      size: 16,
                      color: selected ? AppColors.white : accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      reaction.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.white,
                        fontSize: 9.8,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
