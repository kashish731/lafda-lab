import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/arcade_button.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/player.dart';
import 'noir_dossier_widgets.dart';

/// Dedicated neo-noir pass-the-phone vault curtain protecting secret role
/// briefings and private suspect ballots between players.
class NoirHandoffVault extends StatelessWidget {
  const NoirHandoffVault({
    super.key,
    required this.nextPlayer,
    required this.stepNumber,
    required this.totalSteps,
    required this.completedCount,
    required this.stampLabel,
    required this.slotPrefix,
    required this.sealedConfirmationText,
    required this.sealedBannerKey,
    required this.subtitle,
    required this.accentColor,
    required this.buttonTone,
    required this.gradientColors,
    required this.onReady,
  });

  final Player nextPlayer;
  final int stepNumber;
  final int totalSteps;
  final int completedCount;
  final String stampLabel;
  final String slotPrefix;
  final String sealedConfirmationText;
  final Key sealedBannerKey;
  final String subtitle;
  final Color accentColor;
  final ArcadeTone buttonTone;
  final List<Color> gradientColors;
  final VoidCallback onReady;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final feedback = AppFeedbackScope.maybeRead(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (completedCount > 0) ...[
          Container(
            key: sealedBannerKey,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs + 3,
            ),
            decoration: BoxDecoration(
              color: AppColors.lime.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: AppColors.lime.withValues(alpha: 0.55)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified_user_rounded,
                  size: 14,
                  color: AppColors.lime,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    sealedConfirmationText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.lime,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
        ],
        ArcadeSurface(
          accentColor: accentColor,
          borderWidth: 2.0,
          glowAlpha: 0.28,
          radius: AppRadius.card + 6,
          gradientColors: gradientColors,
          padding: EdgeInsets.zero,
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: NoirDossierBackdropPainter(
                      accentColor: accentColor,
                      secondaryColor: AppColors.arcadeMint,
                      beamAlpha: 0.18,
                      reticleCenter: const Alignment(0, -0.22),
                      reticleRadius: 54,
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NoirHazardStripe(color: accentColor, height: 7),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md + 2,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              StickerStamp(
                                label: stampLabel,
                                backgroundColor: accentColor,
                                outlined: true,
                                icon: Icons.shield_outlined,
                                fontSize: 9.5,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm + 2,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.obsidian.withValues(
                                    alpha: 0.78,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  border: Border.all(
                                    color: accentColor.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Text(
                                  '$slotPrefix $stepNumber OF $totalSteps',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.warmCream,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg - 2),
                        Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.obsidian.withValues(
                                  alpha: 0.58,
                                ),
                                border: Border.all(
                                  color: accentColor.withValues(alpha: 0.72),
                                  width: 1.8,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: accentColor.withValues(alpha: 0.30),
                                    blurRadius: 24,
                                  ),
                                ],
                              ),
                              child: PlayerAvatar(
                                nickname: nextPlayer.nickname,
                                avatarIndex: nextPlayer.avatarIndex,
                                size: 74,
                                highlighted: true,
                              ),
                            ),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: accentColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.obsidian,
                                    width: 2.2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.visibility_off_rounded,
                                  size: 14,
                                  color: AppColors.obsidian,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md + 2),
                        Text(
                          'Pass the phone to ${nextPlayer.nickname}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs + 2),
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.mutedCream,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md + 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.lock_rounded,
                              size: 12,
                              color: accentColor.withValues(alpha: 0.85),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'EVERYONE ELSE · EYES OFF THE SCREEN',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: accentColor.withValues(alpha: 0.9),
                                  fontSize: 9.2,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm + 4),
                        ArcadeButton(
                          label: "I'm ${nextPlayer.nickname} — tap to reveal",
                          icon: Icons.fingerprint_rounded,
                          tone: buttonTone,
                          height: 54,
                          onPressed: () {
                            feedback?.playCardFlip();
                            onReady();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Symmetrical police-lineup style private suspect selector excluding the
/// active voter.
class NoirMugshotVotingBooth extends StatelessWidget {
  const NoirMugshotVotingBooth({
    super.key,
    required this.voter,
    required this.category,
    required this.allPlayers,
    required this.suspects,
    required this.selectedSuspectId,
    required this.onSelectSuspect,
  });

  final Player voter;
  final String category;
  final List<Player> allPlayers;
  final List<Player> suspects;
  final String? selectedSuspectId;
  final ValueChanged<String> onSelectSuspect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = noirBalancedRows(suspects);
    final subjectNumberById = {
      for (var i = 0; i < allPlayers.length; i++)
        allPlayers[i].id: (i + 1).toString().padLeft(2, '0'),
    };
    final compact = suspects.length >= 5;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArcadeSurface(
          accentColor: AppColors.coral,
          borderWidth: 1.8,
          glowAlpha: 0.24,
          gradientColors: NoirPalette.crimsonCard,
          padding: EdgeInsets.zero,
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: NoirDossierBackdropPainter(
                      accentColor: AppColors.coral,
                      beamAlpha: 0.16,
                      showBrackets: true,
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const NoirHazardStripe(color: AppColors.coral, height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md + 2,
                      vertical: AppSpacing.md,
                    ),
                    child: Column(
                      children: [
                        StickerStamp(
                          label: "${voter.nickname}'s secret vote",
                          backgroundColor: AppColors.coral,
                          icon: Icons.how_to_vote_rounded,
                          fontSize: 9.8,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Who is bluffing about "$category"?',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'You cannot vote for yourself. Individual votes stay secret.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.mutedCream,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const NoirSectionTag(
          icon: Icons.person_search_rounded,
          label: 'SUSPECT LINEUP · TAP TO SELECT',
          color: AppColors.coral,
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var r = 0; r < rows.length; r++) ...[
          _buildLineupRow(
            context,
            row: rows[r],
            maxColumns: suspects.length <= 4 ? 2 : 3,
            subjectNumberById: subjectNumberById,
            compact: compact,
          ),
          if (r + 1 < rows.length) const SizedBox(height: AppSpacing.sm + 2),
        ],
      ],
    );
  }

  Widget _buildLineupRow(
    BuildContext context, {
    required List<Player> row,
    required int maxColumns,
    required Map<String, String> subjectNumberById,
    required bool compact,
  }) {
    final hasSelection = selectedSuspectId != null;
    if (row.length < maxColumns) {
      return LayoutBuilder(
        builder: (context, constraints) {
          const gap = AppSpacing.sm + 2;
          final tileWidth =
              (constraints.maxWidth - gap * (maxColumns - 1)) / maxColumns;
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < row.length; i++) ...[
                SizedBox(
                  width: tileWidth,
                  child: _MugshotTile(
                    player: row[i],
                    subjectCode: subjectNumberById[row[i].id] ?? '00',
                    isSelected: row[i].id == selectedSuspectId,
                    isDimmed: hasSelection && row[i].id != selectedSuspectId,
                    compact: compact,
                    onTap: () {
                      AppFeedbackScope.maybeRead(context)?.playSelect();
                      onSelectSuspect(row[i].id);
                    },
                  ),
                ),
                if (i + 1 < row.length) const SizedBox(width: gap),
              ],
            ],
          );
        },
      );
    }
    return Row(
      children: [
        for (var i = 0; i < row.length; i++) ...[
          Expanded(
            child: _MugshotTile(
              player: row[i],
              subjectCode: subjectNumberById[row[i].id] ?? '00',
              isSelected: row[i].id == selectedSuspectId,
              isDimmed: hasSelection && row[i].id != selectedSuspectId,
              compact: compact,
              onTap: () {
                AppFeedbackScope.maybeRead(context)?.playSelect();
                onSelectSuspect(row[i].id);
              },
            ),
          ),
          if (i + 1 < row.length) const SizedBox(width: AppSpacing.sm + 2),
        ],
      ],
    );
  }
}

class _MugshotTile extends StatelessWidget {
  const _MugshotTile({
    required this.player,
    required this.subjectCode,
    required this.isSelected,
    required this.isDimmed,
    required this.compact,
    required this.onTap,
  });

  final Player player;
  final String subjectCode;
  final bool isSelected;
  final bool isDimmed;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.card - 2);

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Select ${player.nickname} as suspect',
      child: TactilePress(
        child: AnimatedOpacity(
          duration: AppMotion.effectiveDuration(context, AppMotion.fast),
          opacity: isDimmed ? 0.68 : 1.0,
          child: AnimatedContainer(
            duration: AppMotion.effectiveDuration(context, AppMotion.fast),
            curve: AppMotion.standardCurve,
            margin: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isSelected
                    ? const [Color(0xFF4D1429), Color(0xFF1F0A1B)]
                    : const [Color(0xFF211A3A), Color(0xFF120E22)],
              ),
              border: Border.all(
                color: isSelected
                    ? AppColors.coral
                    : AppColors.outlineDark.withValues(alpha: 0.9),
                width: isSelected ? 2.2 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? AppColors.coralLedge
                      : AppColors.surfaceLedge,
                  offset: const Offset(0, 4),
                  blurRadius: 0,
                ),
                if (isSelected)
                  BoxShadow(
                    color: AppColors.coral.withValues(alpha: 0.34),
                    blurRadius: 16,
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card - 3.5),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: Key('suspect-option-${player.id}'),
                  onTap: onTap,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _LineupGaugePainter(
                              color: isSelected
                                  ? AppColors.coral
                                  : AppColors.arcadeMint,
                              highlighted: isSelected,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 6 : AppSpacing.sm + 2,
                          vertical: compact
                              ? AppSpacing.sm + 2
                              : AppSpacing.md - 2,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'SUBJ-$subjectCode',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 8.4,
                                letterSpacing: 0.8,
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? const Color(0xFFFFC1B4)
                                    : AppColors.subtleCream,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            SizedBox(height: compact ? 6 : 8),
                            PlayerAvatar(
                              nickname: player.nickname,
                              avatarIndex: player.avatarIndex,
                              size: compact ? 44 : 52,
                              highlighted: isSelected,
                            ),
                            SizedBox(height: compact ? 6 : 8),
                            SizedBox(
                              width: double.infinity,
                              child: Text(
                                player.nickname,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontSize: compact ? 12.5 : 14,
                                  color: isSelected
                                      ? AppColors.white
                                      : AppColors.warmCream,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            // Fixed micro-slot keeps sibling heights uniform.
                            SizedBox(
                              height: 15,
                              child: isSelected
                                  ? Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.coral,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'SUSPECT',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: AppColors.obsidian,
                                              fontSize: 8.0,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.6,
                                            ),
                                      ),
                                    )
                                  : Text(
                                      'TAP TO FLAG',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: AppColors.subtleCream
                                                .withValues(alpha: 0.52),
                                            fontSize: 7.5,
                                            letterSpacing: 0.5,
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
          ),
        ),
      ),
    );
  }
}

class _LineupGaugePainter extends CustomPainter {
  const _LineupGaugePainter({required this.color, required this.highlighted});

  final Color color;
  final bool highlighted;

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = color.withValues(alpha: highlighted ? 0.14 : 0.065)
      ..strokeWidth = 0.9;
    final top = 22.0;
    final bottom = size.height * 0.68;
    for (double y = top; y <= bottom; y += 9) {
      final isMajor = ((y - top) / 9).round().isEven;
      canvas.drawLine(
        Offset(isMajor ? 6 : 12, y),
        Offset(size.width - (isMajor ? 6 : 12), y),
        linePaint,
      );
    }
    if (highlighted) {
      final cone = Path()
        ..moveTo(size.width * 0.5, 0)
        ..lineTo(0, size.height * 0.72)
        ..lineTo(size.width, size.height * 0.72)
        ..close();
      canvas.drawPath(
        cone,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0.24),
              color.withValues(alpha: 0.0),
            ],
          ).createShader(cone.getBounds()),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LineupGaugePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.highlighted != highlighted;
}

/// Suspenseful wax-sealed verdict dossier displayed once all players have
/// locked their private suspect vote.
class NoirSealedVerdictCard extends StatelessWidget {
  const NoirSealedVerdictCard({
    super.key,
    required this.roundNumber,
    required this.totalVotes,
  });

  final int roundNumber;
  final int totalVotes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final caseCode = roundNumber.toString().padLeft(2, '0');

    return ArcadeSurface(
      accentColor: AppColors.lime,
      borderWidth: 2.1,
      glowAlpha: 0.30,
      radius: AppRadius.card + 6,
      gradientColors: NoirPalette.verdictCard,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: NoirDossierBackdropPainter(
                  accentColor: AppColors.lime,
                  secondaryColor: AppColors.coral,
                  beamAlpha: 0.16,
                  showRedStrings: true,
                  reticleCenter: Alignment(0, -0.32),
                  reticleRadius: 56,
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const NoirHazardStripe(color: AppColors.lime, height: 8),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg + 4,
                  AppSpacing.lg,
                  AppSpacing.lg + 4,
                ),
                child: Column(
                  children: [
                    Text(
                      'CASE FILE #$caseCode · ENVELOPE LOCKED',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.arcadeMint,
                        fontSize: 9.8,
                        letterSpacing: 1.0,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md + 2),
                    SizedBox(
                      width: 108,
                      height: 112,
                      child: CustomPaint(
                        painter: _WaxSealPainter(),
                        child: const Align(
                          alignment: Alignment(0, -0.10),
                          child: Icon(
                            Icons.gavel_rounded,
                            size: 36,
                            color: AppColors.warmCream,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const StickerStamp(
                      label: 'VERDICT SEALED',
                      backgroundColor: AppColors.lime,
                      icon: Icons.verified_rounded,
                    ),
                    const SizedBox(height: AppSpacing.sm + 4),
                    Text(
                      'All votes are locked in',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs + 2),
                    Text(
                      'Gather round the screen to see who the room suspects.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedCream,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md + 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.obsidian.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: AppColors.outlineBright.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Text(
                        '$totalVotes SEALED BALLOTS · IDENTITIES STILL HIDDEN',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.mutedCream,
                          fontSize: 9.2,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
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

class _WaxSealPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.44);
    final outerR = size.width * 0.41;

    // Twin satin dossier ribbon tails hanging beneath the wax stamp.
    final leftRibbon = Path()
      ..moveTo(center.dx - 18, center.dy + 18)
      ..lineTo(center.dx - 32, size.height - 2)
      ..lineTo(center.dx - 17, size.height - 13)
      ..lineTo(center.dx - 5, size.height)
      ..lineTo(center.dx - 2, center.dy + 22)
      ..close();
    final rightRibbon = Path()
      ..moveTo(center.dx + 18, center.dy + 18)
      ..lineTo(center.dx + 32, size.height - 2)
      ..lineTo(center.dx + 17, size.height - 13)
      ..lineTo(center.dx + 5, size.height)
      ..lineTo(center.dx + 2, center.dy + 22)
      ..close();
    final ribbonPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF972742), Color(0xFF531126)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(leftRibbon, ribbonPaint);
    canvas.drawPath(rightRibbon, ribbonPaint);

    // Scalloped wax seal outer rim.
    final sealPath = Path();
    const lobes = 14;
    const steps = lobes * 10;
    for (var i = 0; i <= steps; i++) {
      final theta = (i / steps) * math.pi * 2;
      final r = outerR + math.sin(theta * lobes) * 3.4;
      final pt = Offset(
        center.dx + math.cos(theta) * r,
        center.dy + math.sin(theta) * r,
      );
      if (i == 0) {
        sealPath.moveTo(pt.dx, pt.dy);
      } else {
        sealPath.lineTo(pt.dx, pt.dy);
      }
    }
    sealPath.close();

    // Soft glow shadow under the wax seal.
    canvas.drawPath(
      sealPath.shift(const Offset(0, 4)),
      Paint()
        ..color = AppColors.coral.withValues(alpha: 0.34)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawPath(
      sealPath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.35),
          radius: 0.95,
          colors: [Color(0xFFFF8C73), AppColors.coral, Color(0xFF8C1D3A)],
        ).createShader(Rect.fromCircle(center: center, radius: outerR + 4)),
    );
    canvas.drawPath(
      sealPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = AppColors.lime.withValues(alpha: 0.72),
    );

    // Recessed inner die ring.
    canvas.drawCircle(
      center,
      outerR * 0.76,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.25, 0.3),
          radius: 0.9,
          colors: [Color(0xFF6B142C), Color(0xFFBA2F4B)],
        ).createShader(Rect.fromCircle(center: center, radius: outerR * 0.76)),
    );
    canvas.drawCircle(
      center,
      outerR * 0.76,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = AppColors.warmAmber.withValues(alpha: 0.62),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
