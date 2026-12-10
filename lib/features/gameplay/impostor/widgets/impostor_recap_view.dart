import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/celebration_burst_overlay.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../domain/games/impostor_engine.dart';
import '../../../../domain/models/impostor_models.dart';
import '../../../../domain/models/player.dart';
import 'clue_round_view.dart';
import 'noir_dossier_widgets.dart';

/// Stamped declassified case-closed poster displaying the round outcome,
/// exposed impostor dossier, secret word + contextual hint, bespoke collectible
/// detective award plaques, final competition-ranked vote tally, and clue log.
class ImpostorRecapView extends StatelessWidget {
  const ImpostorRecapView({
    super.key,
    required this.outcome,
    required this.record,
    required this.playerCount,
  });

  final ImpostorOutcome outcome;
  final ImpostorRoundRecord record;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final impostor = record.impostor;
    final crewWon = outcome == ImpostorOutcome.crewCaughtImpostor;

    final (
      eyebrow,
      headline,
      subhead,
      statusBadge,
      accent,
      bg,
    ) = switch (outcome) {
      ImpostorOutcome.crewCaughtImpostor => (
        'CASE CLOSED · CREW WINS',
        'Crew wins!',
        record.guessedWord == null
            ? '${impostor.nickname} was caught and passed on the final guess.'
            : '${impostor.nickname} was caught and guessed '
                  '"${record.guessedWord}".',
        'APPREHENDED',
        AppColors.lime,
        NoirPalette.crewCard,
      ),
      ImpostorOutcome.impostorGuessedWord => (
        'PLOT TWIST · IMPOSTOR WINS',
        '${impostor.nickname} stole the win!',
        'Caught in the vote, then nailed "${record.secretWord}" under pressure.',
        'HEIST COMPLETE',
        AppColors.coral,
        NoirPalette.crimsonCard,
      ),
      ImpostorOutcome.impostorEscaped => (
        'CASE UNSOLVED · IMPOSTOR WINS',
        record.wasTieVote
            ? 'Split vote — ${impostor.nickname} escapes!'
            : '${impostor.nickname} slipped away!',
        record.wasTieVote
            ? 'The room deadlocked and let The Impostor walk.'
            : 'The room voted for the wrong suspect.',
        'AT LARGE',
        AppColors.coral,
        NoirPalette.crimsonCard,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            ArcadeSurface(
              accentColor: accent,
              borderWidth: 2.2,
              glowAlpha: 0.34,
              radius: AppRadius.card + 6,
              gradientColors: bg,
              padding: EdgeInsets.zero,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: NoirDossierBackdropPainter(
                          accentColor: accent,
                          secondaryColor: crewWon
                              ? AppColors.arcadeMint
                              : AppColors.warmAmber,
                          beamAlpha: 0.22,
                          dualBeams: true,
                          showRedStrings: !crewWon,
                        ),
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      NoirHazardStripe(color: accent, height: 8),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StickerStamp(
                              label: eyebrow,
                              backgroundColor: accent,
                              icon: crewWon
                                  ? Icons.verified_rounded
                                  : Icons.local_fire_department_rounded,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              headline,
                              key: const Key('impostor-outcome-headline'),
                              style: theme.textTheme.displayMedium?.copyWith(
                                color: AppColors.white,
                                fontSize: 27,
                                height: 1.14,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs + 2),
                            Text(
                              subhead,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.mutedCream,
                                height: 1.38,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            // Exposed impostor identity card strip.
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.sm + 4),
                              decoration: BoxDecoration(
                                color: AppColors.obsidian.withValues(
                                  alpha: 0.62,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.button + 2,
                                ),
                                border: Border.all(
                                  color: AppColors.coral.withValues(
                                    alpha: 0.55,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  PlayerAvatar(
                                    nickname: impostor.nickname,
                                    avatarIndex: impostor.avatarIndex,
                                    size: 50,
                                    highlighted: true,
                                  ),
                                  const SizedBox(width: AppSpacing.sm + 4),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'THE IMPOSTOR',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: AppColors.coral,
                                                fontSize: 9.4,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.9,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          impostor.nickname,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleLarge
                                              ?.copyWith(
                                                color: AppColors.white,
                                                fontWeight: FontWeight.w900,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color: accent.withValues(alpha: 0.72),
                                      ),
                                    ),
                                    child: Text(
                                      statusBadge,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: accent,
                                            fontSize: 8.2,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.5,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm + 4),
                            // Declassified secret word + impostor hint dossier.
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xE00C181C),
                                    Color(0xF0080B14),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.button + 2,
                                ),
                                border: Border.all(
                                  color: AppColors.lime.withValues(alpha: 0.68),
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    child: Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: AppSpacing.xs,
                                      runSpacing: AppSpacing.xs,
                                      children: [
                                        Text(
                                          'SECRET WORD · ${record.category.toUpperCase()}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: AppColors.lime,
                                                fontSize: 9.6,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.85,
                                              ),
                                        ),
                                        Text(
                                          'DECLASSIFIED',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: AppColors.arcadeMint,
                                                fontSize: 8.6,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.7,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs + 2),
                                  Text(
                                    '⚡ ${record.secretWord}',
                                    key: const Key('recap-secret-word'),
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                          color: AppColors.white,
                                          fontWeight: FontWeight.w900,
                                        ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs + 2),
                                  Text(
                                    'Impostor hint: ${record.impostorHint}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.mutedCream,
                                    ),
                                  ),
                                  if (record.guessedWord != null) ...[
                                    const SizedBox(height: AppSpacing.sm),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            (outcome ==
                                                        ImpostorOutcome
                                                            .impostorGuessedWord
                                                    ? AppColors.coral
                                                    : AppColors.arcadeMint)
                                                .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.sm,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            outcome ==
                                                    ImpostorOutcome
                                                        .impostorGuessedWord
                                                ? Icons.check_circle_rounded
                                                : Icons.cancel_rounded,
                                            size: 13,
                                            color:
                                                outcome ==
                                                    ImpostorOutcome
                                                        .impostorGuessedWord
                                                ? AppColors.coral
                                                : AppColors.arcadeMint,
                                          ),
                                          const SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              'Guess: "${record.guessedWord}" · '
                                              '${outcome == ImpostorOutcome.impostorGuessedWord ? 'EXACT MATCH' : 'MISSED'}',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: AppColors.warmCream,
                                                    fontSize: 9.8,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                          ),
                                        ],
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
                ],
              ),
            ),
            Positioned.fill(
              child: CelebrationBurstOverlay(
                burstKey: 'imp-recap-${record.roundNumber}-${outcome.name}',
              ),
            ),
          ],
        ),

        if (record.awards.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md + 4),
          NoirSectionTag(
            icon: Icons.workspace_premium_rounded,
            label: 'ROUND AWARDS',
            color: AppColors.warmAmber,
            trailing: Text(
              'CASE HONOURS',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.subtleCream,
                fontSize: 9,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          for (final award in record.awards)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
              child: _DetectiveAwardPlaque(award: award),
            ),
        ],

        const SizedBox(height: AppSpacing.sm),
        NoirTallyBoard(
          title: 'FINAL CASE TALLY',
          tallies: record.tallies,
          maxPossibleVotes: playerCount,
          highlightedPlayerIds: {impostor.id},
          highlightBadgeLabel: 'IMPOSTOR',
        ),

        if (record.clueTurns.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ClueHistoryCard(turns: record.clueTurns),
        ],
      ],
    );
  }
}

class _AwardThemeSpec {
  const _AwardThemeSpec({
    required this.ribbonTag,
    required this.icon,
    required this.accent,
    required this.foilHighlight,
    required this.gradient,
  });

  final String ribbonTag;
  final IconData icon;
  final Color accent;
  final Color foilHighlight;
  final List<Color> gradient;

  static _AwardThemeSpec forTitle(String title) {
    return switch (title) {
      'Best Poker Face' => const _AwardThemeSpec(
        ribbonTag: 'MASTER OF BLUFF',
        icon: Icons.psychology_alt_rounded,
        accent: AppColors.warmAmber,
        foilHighlight: AppColors.electricPurple,
        gradient: NoirPalette.violetDesk,
      ),
      'Most Suspicious Clue' => const _AwardThemeSpec(
        ribbonTag: 'PRIME EXHIBIT',
        icon: Icons.manage_search_rounded,
        accent: AppColors.coral,
        foilHighlight: AppColors.warmAmber,
        gradient: NoirPalette.amberFoil,
      ),
      'Master Manipulator' => const _AwardThemeSpec(
        ribbonTag: 'GHOST OPERATIVE',
        icon: Icons.visibility_off_rounded,
        accent: AppColors.flaskMagenta,
        foilHighlight: AppColors.warmAmber,
        gradient: NoirPalette.crimsonCard,
      ),
      'Smoothest Bluff' => const _AwardThemeSpec(
        ribbonTag: 'LAST-SECOND HEIST',
        icon: Icons.bolt_rounded,
        accent: AppColors.lime,
        foilHighlight: AppColors.coral,
        gradient: NoirPalette.amberFoil,
      ),
      'Eagle-Eyed Crew' => const _AwardThemeSpec(
        ribbonTag: 'CASE CRACKED',
        icon: Icons.verified_user_rounded,
        accent: AppColors.lime,
        foilHighlight: AppColors.arcadeMint,
        gradient: NoirPalette.mintFoil,
      ),
      _ => const _AwardThemeSpec(
        ribbonTag: 'DISTINGUISHED RECORD',
        icon: Icons.workspace_premium_rounded,
        accent: AppColors.lime,
        foilHighlight: AppColors.warmAmber,
        gradient: NoirPalette.slateCard,
      ),
    };
  }
}

/// Collectible detective achievement plaque highlighting earned round honours
/// such as *Best Poker Face*, *Most Suspicious Clue*, and *Smoothest Bluff*.
class _DetectiveAwardPlaque extends StatelessWidget {
  const _DetectiveAwardPlaque({required this.award});

  final ImpostorAward award;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = _AwardThemeSpec.forTitle(award.title);
    final recipientNames = award.recipients.map((p) => p.nickname).join(', ');
    final keySlug = award.title.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]+'),
      '-',
    );

    return ArcadeSurface(
      key: Key('impostor-award-$keySlug'),
      accentColor: spec.accent,
      borderWidth: 1.9,
      glowAlpha: 0.24,
      radius: AppRadius.card + 2,
      gradientColors: spec.gradient,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: NoirDossierBackdropPainter(
                  accentColor: spec.accent,
                  secondaryColor: spec.foilHighlight,
                  beamAlpha: 0.16,
                  showGrid: false,
                  showBrackets: true,
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NoirHazardStripe(color: spec.accent, height: 5, alpha: 0.78),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm + 5,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 58,
                      height: 62,
                      child: CustomPaint(
                        painter: _AwardMedallionPainter(
                          accent: spec.accent,
                          foilHighlight: spec.foilHighlight,
                        ),
                        child: Align(
                          alignment: const Alignment(0, -0.14),
                          child: Icon(
                            spec.icon,
                            size: 24,
                            color: AppColors.obsidian,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6.5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: spec.accent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: spec.accent.withValues(alpha: 0.65),
                              ),
                            ),
                            child: Text(
                              spec.ribbonTag,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: spec.accent,
                                fontSize: 8.4,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.75,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            award.title.toUpperCase(),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            award.subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.mutedCream,
                              height: 1.32,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.obsidian.withValues(alpha: 0.68),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              border: Border.all(
                                color: spec.accent.withValues(alpha: 0.36),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _RecipientAvatarStack(
                                  recipients: award.recipients,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    recipientNames,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: AppColors.warmCream,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 11.8,
                                        ),
                                  ),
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
            ],
          ),
        ],
      ),
    );
  }
}

class _RecipientAvatarStack extends StatelessWidget {
  const _RecipientAvatarStack({required this.recipients});

  final List<Player> recipients;

  @override
  Widget build(BuildContext context) {
    final visible = recipients.take(3).toList(growable: false);
    if (visible.length == 1) {
      final p = visible.first;
      return PlayerAvatar(
        nickname: p.nickname,
        avatarIndex: p.avatarIndex,
        size: 22,
        highlighted: true,
      );
    }
    return SizedBox(
      width: 22.0 + (visible.length - 1) * 14.0,
      height: 22,
      child: Stack(
        children: [
          for (var i = 0; i < visible.length; i++)
            Positioned(
              left: i * 14.0,
              child: PlayerAvatar(
                nickname: visible[i].nickname,
                avatarIndex: visible[i].avatarIndex,
                size: 22,
                highlighted: i == 0,
              ),
            ),
        ],
      ),
    );
  }
}

class _AwardMedallionPainter extends CustomPainter {
  const _AwardMedallionPainter({
    required this.accent,
    required this.foilHighlight,
  });

  final Color accent;
  final Color foilHighlight;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.42);
    final r = size.width * 0.43;

    // Hanging badge tails.
    final tailPaint = Paint()..color = foilHighlight.withValues(alpha: 0.72);
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - 11, center.dy + 12)
        ..lineTo(center.dx - 17, size.height - 1)
        ..lineTo(center.dx - 9, size.height - 7)
        ..lineTo(center.dx - 2, size.height)
        ..close(),
      tailPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(center.dx + 11, center.dy + 12)
        ..lineTo(center.dx + 17, size.height - 1)
        ..lineTo(center.dx + 9, size.height - 7)
        ..lineTo(center.dx + 2, size.height)
        ..close(),
      tailPaint,
    );

    // Fluted star crest silhouette.
    final path = Path();
    const points = 12;
    for (var i = 0; i < points * 2; i++) {
      final theta = (i / (points * 2)) * math.pi * 2 - math.pi / 2;
      final radius = i.isEven ? r : r * 0.85;
      final pt = Offset(
        center.dx + math.cos(theta) * radius,
        center.dy + math.sin(theta) * radius,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..color = accent.withValues(alpha: 0.34)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.warmCream, accent, foilHighlight],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawCircle(
      center,
      r * 0.72,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = AppColors.obsidian.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _AwardMedallionPainter oldDelegate) =>
      oldDelegate.accent != accent ||
      oldDelegate.foilHighlight != foilHighlight;
}
