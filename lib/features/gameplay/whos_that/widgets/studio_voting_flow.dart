import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/arcade_button.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/player.dart';
import 'studio_show_stage.dart';

/// Anonymous studio voting-desk progress tracker.
///
/// Privacy contract: shows ONLY the locked ballot count (`X OF Y VOTES LOCKED`)
/// and neutral sealed/active/pending desk lamps — never candidate names, vote
/// totals, or individual voter picks.
class StudioBallotTracker extends StatelessWidget {
  const StudioBallotTracker({
    super.key,
    required this.lockedCount,
    required this.totalVoters,
    required this.isAllLocked,
  });

  final int lockedCount;
  final int totalVoters;
  final bool isAllLocked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safeTotal = math.max(1, totalVoters);
    final progress = (lockedCount / safeTotal).clamp(0.0, 1.0);
    final motion = AppMotion.effectiveDuration(context, AppMotion.fast);

    return Container(
      padding: const EdgeInsets.fromLTRB(13, 10, 13, 11),
      decoration: BoxDecoration(
        color: const Color(0xD6150B2E),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: isAllLocked
              ? AppColors.lime.withValues(alpha: 0.85)
              : studioGoldBright.withValues(alpha: 0.34),
          width: isAllLocked ? 1.6 : 1.1,
        ),
        boxShadow: isAllLocked
            ? [
                BoxShadow(
                  color: AppColors.lime.withValues(alpha: 0.20),
                  blurRadius: 16,
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isAllLocked ? Icons.verified_rounded : Icons.lock_rounded,
                size: 15,
                color: AppColors.lime,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '$lockedCount OF $totalVoters VOTES LOCKED',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.lime,
                    fontSize: 10.6,
                    letterSpacing: 1.0,
                    fontFeatures: AppTextStyles.tabularFigures,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.visibility_off_rounded,
                      size: 11,
                      color: AppColors.warmCream.withValues(alpha: 0.78),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'SECRET',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.warmCream.withValues(alpha: 0.8),
                        fontSize: 8.6,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              for (var i = 0; i < totalVoters; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: AnimatedContainer(
                    duration: motion,
                    height: 22,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      gradient: i < lockedCount
                          ? const LinearGradient(
                              colors: [Color(0xFFE9F56C), Color(0xFFB7DC3A)],
                            )
                          : null,
                      color: i < lockedCount
                          ? null
                          : (i == lockedCount && !isAllLocked
                                ? AppColors.coral.withValues(alpha: 0.24)
                                : const Color(0x990B0619)),
                      border: Border.all(
                        color: i < lockedCount
                            ? AppColors.lime
                            : (i == lockedCount && !isAllLocked
                                  ? AppColors.coral
                                  : Colors.white.withValues(alpha: 0.14)),
                        width: i == lockedCount && !isAllLocked ? 1.4 : 1.0,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      i < lockedCount
                          ? Icons.lock_rounded
                          : (i == lockedCount && !isAllLocked
                                ? Icons.how_to_vote_rounded
                                : Icons.lock_open_rounded),
                      size: 12,
                      color: i < lockedCount
                          ? AppColors.obsidian
                          : (i == lockedCount && !isAllLocked
                                ? AppColors.coral
                                : Colors.white.withValues(alpha: 0.30)),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Container(
              height: 4,
              color: Colors.white.withValues(alpha: 0.08),
              child: AnimatedFractionallySizedBox(
                duration: motion,
                curve: Curves.easeOutCubic,
                widthFactor: progress,
                alignment: Alignment.centerLeft,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.electricPurple, AppColors.lime],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Backstage VIP privacy handoff curtain shown between voters so no previous
/// selection can ever be glimpsed. Surfaces a crisp sealed-ballot confirmation
/// badge immediately after each locked vote (`lockedCount > 0`).
class StudioHandoffVault extends StatelessWidget {
  const StudioHandoffVault({
    super.key,
    required this.nextPlayer,
    required this.voterNumber,
    required this.totalVoters,
    required this.lockedCount,
    required this.onReady,
  });

  final Player nextPlayer;
  final int voterNumber;
  final int totalVoters;
  final int lockedCount;
  final VoidCallback onReady;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final playerTint = playerAvatarColor(nextPlayer.avatarIndex);

    return TweenAnimationBuilder<double>(
      key: ValueKey('wt-vault-${nextPlayer.id}-$voterNumber'),
      tween: Tween(begin: reducedMotion ? 1.0 : 0.93, end: 1.0),
      duration: AppMotion.effectiveDuration(context, AppMotion.reveal),
      curve: AppMotion.revealCurve,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (lockedCount > 0) ...[
            Container(
              key: const Key('ballot-sealed-confirmation'),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs + 4,
              ),
              decoration: BoxDecoration(
                color: AppColors.arcadeMint.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: AppColors.arcadeMint.withValues(alpha: 0.72),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: AppColors.arcadeMint,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'Ballot #$lockedCount sealed & hidden from view',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 4),
          ],
          ArcadeSurface(
            accentColor: AppColors.electricPurple,
            borderWidth: 2.0,
            glowAlpha: 0.34,
            radius: AppRadius.card + 8,
            padding: EdgeInsets.zero,
            gradientColors: const [
              Color(0xFF331B6B),
              Color(0xFF1A0E3D),
              Color(0xFF0E0721),
            ],
            child: CustomPaint(
              painter: StudioSpotlightsPainter(
                leftBeamColor: playerTint,
                rightBeamColor: AppColors.electricPurple,
                centerOverheadOnly: true,
                beamAlpha: 0.30,
                showCornerBrackets: true,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg + 6,
                  AppSpacing.lg,
                  AppSpacing.lg + 2,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Overhead booth indicator lamp bar.
                    Container(
                      width: 48,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.lime,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.lime.withValues(alpha: 0.8),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md + 2),
                    const StickerStamp(
                      label: 'VOTING BOOTH · EYES OFF',
                      backgroundColor: AppColors.lime,
                      icon: Icons.visibility_off_rounded,
                      angle: -0.02,
                    ),
                    const SizedBox(height: AppSpacing.lg + 2),
                    StudioSpotlightPedestal(
                      glowColor: playerTint,
                      width: 146,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 124,
                            height: 124,
                            child: CustomPaint(
                              painter: _VaultRingsPainter(color: playerTint),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(3.2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.lime,
                                width: 2.4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: playerTint.withValues(alpha: 0.56),
                                  blurRadius: 24,
                                ),
                              ],
                            ),
                            child: PlayerAvatar(
                              nickname: nextPlayer.nickname,
                              avatarIndex: nextPlayer.avatarIndex,
                              size: 80,
                              highlighted: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.obsidian.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: studioGoldBright.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        'CONTESTANT $voterNumber OF $totalVoters',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: studioGoldBright,
                          fontSize: 9.8,
                          letterSpacing: 1.2,
                          fontFeatures: AppTextStyles.tabularFigures,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm + 2),
                    Text(
                      'Pass the phone to ${nextPlayer.nickname}',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs + 2),
                    Text(
                      'Tilt the screen away — previous picks are completely hidden.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    ArcadeButton(
                      label: "I'm ${nextPlayer.nickname} — tap to reveal",
                      icon: Icons.lock_open_rounded,
                      tone: ArcadeTone.purple,
                      height: 58,
                      onPressed: () {
                        AppFeedbackScope.maybeRead(context)?.playCardFlip();
                        onReady();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VaultRingsPainter extends CustomPainter {
  const _VaultRingsPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final outerR = size.width / 2 - 2;
    canvas.drawCircle(
      c,
      outerR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = color.withValues(alpha: 0.36),
    );
    const segs = 12;
    const arc = (math.pi * 2) / segs;
    final dashPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..color = studioGoldBright.withValues(alpha: 0.50);
    for (var i = 0; i < segs; i += 2) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: outerR - 8),
        i * arc,
        arc * 0.65,
        false,
        dashPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VaultRingsPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Private studio ballot booth pairing the centered question plaque with a
/// balanced, symmetrically centered contestant podium grid (3–8 players).
///
/// Preserves `Key('vote-option-${player.id}')` on every selectable podium.
class StudioVotingBooth extends StatelessWidget {
  const StudioVotingBooth({
    super.key,
    required this.voter,
    required this.promptText,
    required this.players,
    required this.selectedCandidateId,
    required this.onSelectCandidate,
  });

  final Player voter;
  final String promptText;
  final List<Player> players;
  final String? selectedCandidateId;
  final ValueChanged<String> onSelectCandidate;

  List<List<Player>> _balancedRows() {
    final n = players.length;
    if (n <= 2) return [players];
    if (n == 3) {
      return [players.sublist(0, 2), players.sublist(2, 3)];
    }
    if (n == 4) {
      return [players.sublist(0, 2), players.sublist(2, 4)];
    }
    if (n == 5) {
      return [players.sublist(0, 3), players.sublist(3, 5)];
    }
    if (n == 6) {
      return [players.sublist(0, 3), players.sublist(3, 6)];
    }
    if (n == 7) {
      return [players.sublist(0, 3), players.sublist(3, 6), players.sublist(6)];
    }
    return [
      players.sublist(0, 3),
      players.sublist(3, 6),
      players.sublist(6, math.min(n, 8)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = _balancedRows();
    final threeCol = players.length >= 5;
    final hasSelection = selectedCandidateId != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArcadeSurface(
          accentColor: AppColors.lime,
          borderWidth: 1.7,
          glowAlpha: 0.24,
          radius: AppRadius.card + 4,
          gradientColors: const [
            Color(0xFF39207A),
            Color(0xFF1E1144),
            Color(0xFF13092D),
          ],
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm + 5,
            AppSpacing.md,
            AppSpacing.md + 2,
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PlayerAvatar(
                    nickname: voter.nickname,
                    avatarIndex: voter.avatarIndex,
                    size: 26,
                    highlighted: true,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: StickerStamp(
                      label: "${voter.nickname}'s secret vote",
                      backgroundColor: AppColors.lime,
                      fontSize: 9.8,
                      angle: -0.015,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              Text(
                promptText,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.white,
                  fontSize: 18.5,
                  height: 1.24,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Tap a spotlight podium to aim your vote.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 11.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final gap = threeCol ? 9.0 : 12.0;
            final cols = threeCol ? 3 : 2;
            final cardW = (constraints.maxWidth - gap * (cols - 1)) / cols;
            return Column(
              children: [
                for (final (rIndex, row) in rows.indexed) ...[
                  if (rIndex > 0) SizedBox(height: gap + 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final (cIndex, candidate) in row.indexed) ...[
                        if (cIndex > 0) SizedBox(width: gap),
                        SizedBox(
                          width: cardW,
                          child: _ContestantVotePodium(
                            key: Key('vote-option-${candidate.id}'),
                            player: candidate,
                            selected: selectedCandidateId == candidate.id,
                            dimmed:
                                hasSelection &&
                                selectedCandidateId != candidate.id,
                            compact: threeCol,
                            isSelf: candidate.id == voter.id,
                            onTap: () => onSelectCandidate(candidate.id),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ContestantVotePodium extends StatelessWidget {
  const _ContestantVotePodium({
    super.key,
    required this.player,
    required this.selected,
    required this.dimmed,
    required this.compact,
    required this.isSelf,
    required this.onTap,
  });

  final Player player;
  final bool selected;
  final bool dimmed;
  final bool compact;
  final bool isSelf;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = playerAvatarColor(player.avatarIndex);
    final radius = BorderRadius.circular(AppRadius.card + 2);
    final motion = AppMotion.effectiveDuration(context, AppMotion.fast);

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: isSelf ? '${player.nickname} (You)' : player.nickname,
      child: AnimatedOpacity(
        duration: motion,
        opacity: dimmed ? 0.62 : 1.0,
        child: TactilePress(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 5, bottom: 4),
                child: AnimatedContainer(
                  duration: motion,
                  curve: AppMotion.standardCurve,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: selected
                          ? const [
                              Color(0xFF425224),
                              Color(0xFF28195A),
                              Color(0xFF150B31),
                            ]
                          : [
                              Color.alphaBlend(
                                tint.withValues(alpha: 0.16),
                                const Color(0xFF23144C),
                              ),
                              const Color(0xFF170D36),
                              const Color(0xFF100826),
                            ],
                    ),
                    border: Border.all(
                      color: selected
                          ? AppColors.lime
                          : tint.withValues(alpha: 0.40),
                      width: selected ? 2.4 : 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: selected
                            ? AppColors.limeLedge
                            : const Color(0xCC070411),
                        offset: Offset(0, selected ? 4.5 : 3),
                        blurRadius: 0,
                      ),
                      if (selected)
                        BoxShadow(
                          color: AppColors.lime.withValues(alpha: 0.42),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.card + 0.5),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          AppFeedbackScope.maybeRead(context)?.playSelect();
                          onTap();
                        },
                        child: CustomPaint(
                          painter: selected
                              ? const StudioSpotlightsPainter(
                                  leftBeamColor: AppColors.lime,
                                  rightBeamColor: AppColors.warmCream,
                                  centerOverheadOnly: true,
                                  beamAlpha: 0.28,
                                  showScanlines: false,
                                  showCornerBrackets: false,
                                )
                              : null,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  6,
                                  compact ? 13 : 16,
                                  6,
                                  compact ? 9 : 12,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AnimatedScale(
                                      scale: selected ? 1.12 : 1.0,
                                      duration: motion,
                                      curve: AppMotion.arcadeBounce,
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: selected
                                                ? AppColors.lime
                                                : tint.withValues(alpha: 0.65),
                                            width: selected ? 2.2 : 1.3,
                                          ),
                                        ),
                                        child: PlayerAvatar(
                                          nickname: player.nickname,
                                          avatarIndex: player.avatarIndex,
                                          size: compact ? 48 : 58,
                                          highlighted: selected,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: compact ? 6 : 8),
                                    Text(
                                      player.nickname,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style:
                                          (compact
                                                  ? theme.textTheme.bodyMedium
                                                  : theme.textTheme.titleMedium)
                                              ?.copyWith(
                                                color: selected
                                                    ? AppColors.white
                                                    : AppColors.warmCream,
                                                fontWeight: FontWeight.w800,
                                              ),
                                    ),
                                    SizedBox(
                                      height: 12,
                                      child: isSelf
                                          ? Text(
                                              'YOU',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: selected
                                                        ? AppColors.lime
                                                        : theme
                                                              .colorScheme
                                                              .onSurfaceVariant,
                                                    fontSize: 8.6,
                                                    letterSpacing: 1.1,
                                                    height: 1.25,
                                                  ),
                                            )
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                              // Subtle backlit studio podium desk bar strip.
                              Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.lime
                                      : tint.withValues(alpha: 0.36),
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
              if (selected)
                Positioned(
                  top: -3,
                  right: compact ? 4 : 8,
                  child: StickerStamp(
                    label: 'PICKED',
                    backgroundColor: AppColors.lime,
                    angle: 0.055,
                    fontSize: compact ? 8.5 : 9.4,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Suspenseful golden wax-sealed results envelope stage shown once all voters
/// have locked their anonymous ballots (`"THE GROUP HAS SPOKEN..."`).
class StudioSealedEnvelopeCard extends StatelessWidget {
  const StudioSealedEnvelopeCard({super.key, required this.totalVoters});

  final int totalVoters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reducedMotion ? 1.0 : 0.90, end: 1.0),
      duration: AppMotion.effectiveDuration(context, AppMotion.reveal),
      curve: AppMotion.revealCurve,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: ArcadeSurface(
        accentColor: studioGoldBright,
        borderWidth: 2.2,
        glowAlpha: 0.36,
        radius: AppRadius.card + 8,
        padding: EdgeInsets.zero,
        gradientColors: const [
          Color(0xFF42228F),
          Color(0xFF231154),
          Color(0xFF100729),
        ],
        child: CustomPaint(
          painter: const StudioSpotlightsPainter(
            leftBeamColor: AppColors.coral,
            rightBeamColor: AppColors.lime,
            beamAlpha: 0.30,
            showMarqueeBulbs: true,
            bulbCountHorizontal: 9,
            bulbCountVertical: 5,
            showCornerBrackets: false,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg + 2,
              AppSpacing.xl + 4,
              AppSpacing.lg + 2,
              AppSpacing.xl,
            ),
            child: Column(
              children: [
                const SizedBox(
                  width: 148,
                  height: 102,
                  child: CustomPaint(painter: _VerdictEnvelopePainter()),
                ),
                const SizedBox(height: AppSpacing.lg),
                const StickerStamp(
                  label: 'THE GROUP HAS SPOKEN...',
                  backgroundColor: AppColors.lime,
                  fontSize: 10.4,
                ),
                const SizedBox(height: AppSpacing.sm + 4),
                Text(
                  'All votes are locked in',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: AppColors.white,
                    fontSize: 26,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Set the phone face-up so everyone can watch the drop. '
                  'All $totalVoters ballots stay anonymous — only totals show.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.36,
                  ),
                ),
                const SizedBox(height: AppSpacing.md + 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.obsidian.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: studioGoldBright.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.campaign_rounded,
                        size: 14,
                        color: studioGoldBright,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'DRUMROLL READY · TAP BELOW',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: studioGoldBright,
                            fontSize: 9.6,
                            letterSpacing: 1.2,
                          ),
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
    );
  }
}

class _VerdictEnvelopePainter extends CustomPainter {
  const _VerdictEnvelopePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(6, 10, size.width - 12, size.height - 16);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(14));

    // Ambient warm golden spotlight aura beneath the floating envelope.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: size.width * 1.08,
        height: size.height * 0.95,
      ),
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.lime.withValues(alpha: 0.30),
            AppColors.coral.withValues(alpha: 0.14),
            Colors.transparent,
          ],
        ).createShader(Offset.zero & size),
    );

    // Drop shadow.
    canvas.drawRRect(
      rrect.shift(const Offset(0, 8)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.56)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Metallic champagne-gold awards envelope body.
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFEDC0),
            Color(0xFFE7C172),
            Color(0xFFBC8D3F),
            Color(0xFF8F6526),
          ],
          stops: [0.0, 0.35, 0.72, 1.0],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipRRect(rrect);

    // Diagonal side & bottom envelope paper folds.
    final mid = Offset(rect.center.dx, rect.center.dy + 4);
    canvas.drawPath(
      Path()
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(mid.dx, mid.dy)
        ..lineTo(rect.right, rect.bottom)
        ..close(),
      Paint()..color = const Color(0x363D2407),
    );

    // Top triangular sealed flap with subtle cast fold shadow.
    final flap = Path()
      ..moveTo(rect.left - 2, rect.top)
      ..lineTo(rect.center.dx, rect.center.dy + 13)
      ..lineTo(rect.right + 2, rect.top)
      ..close();
    canvas.drawPath(
      flap.shift(const Offset(0, 4)),
      Paint()
        ..color = const Color(0x66221203)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      flap,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF4D6), Color(0xFFE5BD6B)],
        ).createShader(rect),
    );
    canvas.drawPath(
      flap,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x88FFFDF4),
    );

    canvas.restore();

    // Crisp outer beveled ivory highlight rim.
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xCCFFF6DD),
    );

    // Embossed crimson-coral wax seal centered over the flap tip.
    final sealCenter = Offset(rect.center.dx, rect.center.dy + 10);
    canvas.drawCircle(
      sealCenter + const Offset(0, 3),
      19,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(
      sealCenter,
      18.5,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.35),
          colors: [Color(0xFFFF9A84), AppColors.coral, Color(0xFFB5254C)],
        ).createShader(Rect.fromCircle(center: sealCenter, radius: 18.5)),
    );
    canvas.drawCircle(
      sealCenter,
      14,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = studioGoldBright.withValues(alpha: 0.78),
    );

    // Four-point lime-ivory star embossed inside the wax seal.
    final star = Path();
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * math.pi / 4;
      final r = i.isEven ? 8.2 : 3.2;
      final pt = Offset(
        sealCenter.dx + math.cos(a) * r,
        sealCenter.dy + math.sin(a) * r,
      );
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = AppColors.lime);
  }

  @override
  bool shouldRepaint(covariant _VerdictEnvelopePainter oldDelegate) => false;
}
