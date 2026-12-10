import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/games/impostor_engine.dart';
import '../../../../domain/models/party_mood.dart';
import '../../../../domain/models/prompts.dart';

/// Shared neo-noir dossier palette helpers strictly anchored to [AppColors].
abstract final class NoirPalette {
  static const List<Color> slateCard = [
    Color(0xFF1F1A36),
    Color(0xFF131024),
    Color(0xFF0A0814),
  ];

  static const List<Color> slateRecessed = [
    Color(0xFF161328),
    Color(0xFF0E0B1A),
  ];

  static const List<Color> crewCard = [
    Color(0xFF152D2B),
    Color(0xFF121830),
    Color(0xFF0A0C18),
  ];

  static const List<Color> crimsonCard = [
    Color(0xFF471124),
    Color(0xFF220B1D),
    Color(0xFF0D0713),
  ];

  static const List<Color> violetDesk = [
    Color(0xFF2A1B4D),
    Color(0xFF17112E),
    Color(0xFF0C091A),
  ];

  static const List<Color> amberFoil = [
    Color(0xFF3E2914),
    Color(0xFF21161C),
    Color(0xFF0F0B16),
  ];

  static const List<Color> mintFoil = [
    Color(0xFF133033),
    Color(0xFF121B2E),
    Color(0xFF0B0E1A),
  ];

  static const List<Color> verdictCard = [
    Color(0xFF24163D),
    Color(0xFF151029),
    Color(0xFF0A0814),
  ];
}

/// Splits 1–8 items into balanced, visually centered grid rows:
/// 1..3 -> single row, 4 -> 2+2, 5 -> 3+2, 6 -> 3+3, 7 -> 3+3+1, 8 -> 3+3+2.
List<List<T>> noirBalancedRows<T>(List<T> items) {
  if (items.isEmpty) return const [];
  final perRow = items.length <= 3
      ? items.length
      : items.length == 4
      ? 2
      : 3;
  return [
    for (var i = 0; i < items.length; i += perRow)
      items.sublist(i, math.min(i + perRow, items.length)),
  ];
}

/// Returns standard competition ranks (`1, 1, 3, ...`) for descending tallies.
List<int> noirCompetitionRanks(List<PlayerVoteTally> tallies) {
  final ranks = <int>[];
  for (var i = 0; i < tallies.length; i++) {
    if (i > 0 && tallies[i].votes == tallies[i - 1].votes) {
      ranks.add(ranks[i - 1]);
    } else {
      ranks.add(i + 1);
    }
  }
  return ranks;
}

/// Crisp diagonal classified hazard tape strip crowning noir dossier panels.
class NoirHazardStripe extends StatelessWidget {
  const NoirHazardStripe({
    super.key,
    required this.color,
    this.height = 8,
    this.alpha = 0.88,
  });

  final Color color;
  final double height;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _NoirHazardStripePainter(color: color, alpha: alpha),
      ),
    );
  }
}

class _NoirHazardStripePainter extends CustomPainter {
  const _NoirHazardStripePainter({required this.color, required this.alpha});

  final Color color;
  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.obsidian);
    final paint = Paint()
      ..color = color.withValues(alpha: alpha)
      ..isAntiAlias = true;
    const stripeW = 11.0;
    for (double x = -size.height; x < size.width + stripeW; x += stripeW * 2) {
      final path = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + size.height, 0)
        ..lineTo(x + size.height + stripeW, 0)
        ..lineTo(x + stripeW, size.height)
        ..close();
      canvas.drawPath(path, paint);
    }
    // Delicate lower divider hairline anchoring the tape onto the dossier body.
    canvas.drawLine(
      Offset(0, size.height - 0.6),
      Offset(size.width, size.height - 0.6),
      Paint()
        ..color = color.withValues(alpha: 0.48)
        ..strokeWidth = 1.2,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NoirHazardStripePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.alpha != alpha;
}

/// Atmospheric detective backdrop drawn behind dossier cards: blueprint dot
/// grid, soft blurred overhead interrogation lamp beam(s), tactical viewfinder
/// corner brackets, optional radar reticle arcs, and optional UV scan sweep.
class NoirDossierBackdropPainter extends CustomPainter {
  const NoirDossierBackdropPainter({
    required this.accentColor,
    this.secondaryColor = AppColors.arcadeMint,
    this.beamAlpha = 0.16,
    this.dualBeams = false,
    this.showGrid = true,
    this.showBrackets = true,
    this.reticleCenter,
    this.reticleRadius = 56,
    this.scanProgress,
    this.showRedStrings = false,
  });

  final Color accentColor;
  final Color secondaryColor;
  final double beamAlpha;
  final bool dualBeams;
  final bool showGrid;
  final bool showBrackets;
  final Alignment? reticleCenter;
  final double reticleRadius;
  final double? scanProgress;
  final bool showRedStrings;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    if (showGrid) {
      final dotPaint = Paint()
        ..color = secondaryColor.withValues(alpha: 0.085)
        ..style = PaintingStyle.fill;
      const step = 20.0;
      for (double y = 12; y < size.height; y += step) {
        for (double x = 12; x < size.width; x += step) {
          canvas.drawCircle(Offset(x, y), 0.95, dotPaint);
        }
      }
    }

    if (showRedStrings) {
      final stringPaint = Paint()
        ..color = AppColors.coral.withValues(alpha: 0.22)
        ..strokeWidth = 1.2
        ..isAntiAlias = true;
      canvas.drawLine(
        Offset(size.width * 0.045, size.height * 0.075),
        Offset(size.width * 0.5, size.height * 0.34),
        stringPaint,
      );
      canvas.drawLine(
        Offset(size.width * 0.955, size.height * 0.085),
        Offset(size.width * 0.5, size.height * 0.34),
        stringPaint,
      );
      canvas.drawLine(
        Offset(size.width * 0.14, size.height * 0.88),
        Offset(size.width * 0.5, size.height * 0.34),
        stringPaint..color = AppColors.coral.withValues(alpha: 0.12),
      );
      canvas.drawLine(
        Offset(size.width * 0.86, size.height * 0.86),
        Offset(size.width * 0.5, size.height * 0.34),
        stringPaint,
      );
      final pinPaint = Paint()..color = AppColors.coral.withValues(alpha: 0.72);
      canvas.drawCircle(
        Offset(size.width * 0.045, size.height * 0.075),
        2.8,
        pinPaint,
      );
      canvas.drawCircle(
        Offset(size.width * 0.955, size.height * 0.085),
        2.8,
        pinPaint,
      );
    }

    if (beamAlpha > 0) {
      if (dualBeams) {
        _paintBeam(
          canvas,
          origin: Offset(size.width * 0.16, -10),
          farLeft: Offset(size.width * 0.24, size.height * 0.95),
          farRight: Offset(size.width * 0.74, size.height * 0.76),
          color: accentColor,
          alpha: beamAlpha,
        );
        _paintBeam(
          canvas,
          origin: Offset(size.width * 0.84, -10),
          farLeft: Offset(size.width * 0.26, size.height * 0.76),
          farRight: Offset(size.width * 0.76, size.height * 0.95),
          color: secondaryColor,
          alpha: beamAlpha * 0.85,
        );
      } else {
        _paintBeam(
          canvas,
          origin: Offset(size.width * 0.5, -12),
          farLeft: Offset(size.width * 0.06, size.height * 0.86),
          farRight: Offset(size.width * 0.94, size.height * 0.86),
          color: accentColor,
          alpha: beamAlpha,
        );
      }
    }

    if (reticleCenter != null) {
      final center = reticleCenter!.alongSize(size);
      _paintReticle(canvas, center, reticleRadius, accentColor);
    }

    if (showBrackets) {
      final bracketPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.42)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.square;
      const inset = 10.0;
      const topInset = 16.0;
      const len = 12.0;
      // Top-left
      canvas.drawPath(
        Path()
          ..moveTo(inset, topInset + len)
          ..lineTo(inset, topInset)
          ..lineTo(inset + len, topInset),
        bracketPaint,
      );
      // Top-right
      canvas.drawPath(
        Path()
          ..moveTo(size.width - inset - len, topInset)
          ..lineTo(size.width - inset, topInset)
          ..lineTo(size.width - inset, topInset + len),
        bracketPaint,
      );
      // Bottom-left
      canvas.drawPath(
        Path()
          ..moveTo(inset, size.height - inset - len)
          ..lineTo(inset, size.height - inset)
          ..lineTo(inset + len, size.height - inset),
        bracketPaint,
      );
      // Bottom-right
      canvas.drawPath(
        Path()
          ..moveTo(size.width - inset - len, size.height - inset)
          ..lineTo(size.width - inset, size.height - inset)
          ..lineTo(size.width - inset, size.height - inset - len),
        bracketPaint,
      );
    }

    if (scanProgress != null && scanProgress! > 0.0 && scanProgress! < 1.0) {
      final y = size.height * scanProgress!;
      final glowRect = Rect.fromLTWH(0, y - 26, size.width, 52);
      canvas.drawRect(
        glowRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accentColor.withValues(alpha: 0.0),
              accentColor.withValues(alpha: 0.26),
              accentColor.withValues(alpha: 0.0),
            ],
          ).createShader(glowRect),
      );
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..color = accentColor.withValues(alpha: 0.85)
          ..strokeWidth = 1.8,
      );
    }

    canvas.restore();
  }

  void _paintBeam(
    Canvas canvas, {
    required Offset origin,
    required Offset farLeft,
    required Offset farRight,
    required Color color,
    required double alpha,
  }) {
    final path = Path()
      ..moveTo(origin.dx, origin.dy)
      ..lineTo(farLeft.dx, farLeft.dy)
      ..lineTo(farRight.dx, farRight.dy)
      ..close();
    final bounds = path.getBounds();
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: alpha),
          color.withValues(alpha: alpha * 0.32),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(bounds)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawPath(path, paint);
  }

  void _paintReticle(Canvas canvas, Offset center, double radius, Color color) {
    final innerPaint = Paint()
      ..color = color.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawCircle(center, radius * 0.82, innerPaint);

    final dashPaint = Paint()
      ..color = color.withValues(alpha: 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.butt;
    const segments = 16;
    const step = (math.pi * 2) / segments;
    final rect = Rect.fromCircle(center: center, radius: radius * 1.14);
    for (var i = 0; i < segments; i++) {
      canvas.drawArc(rect, i * step, step * 0.56, false, dashPaint);
    }

    final outerPaint = Paint()
      ..color = color.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, radius * 1.48, outerPaint);

    // Subtle compass crosshair ticks outside the dashed ring.
    final tickPaint = Paint()
      ..color = color.withValues(alpha: 0.34)
      ..strokeWidth = 1.3;
    for (var i = 0; i < 4; i++) {
      final angle = i * (math.pi / 2);
      final p1 = Offset(
        center.dx + math.cos(angle) * (radius * 1.02),
        center.dy + math.sin(angle) * (radius * 1.02),
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * (radius * 1.32),
        center.dy + math.sin(angle) * (radius * 1.32),
      );
      canvas.drawLine(p1, p2, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant NoirDossierBackdropPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor ||
      oldDelegate.secondaryColor != secondaryColor ||
      oldDelegate.beamAlpha != beamAlpha ||
      oldDelegate.dualBeams != dualBeams ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.showBrackets != showBrackets ||
      oldDelegate.reticleCenter != reticleCenter ||
      oldDelegate.reticleRadius != reticleRadius ||
      oldDelegate.scanProgress != scanProgress ||
      oldDelegate.showRedStrings != showRedStrings;
}

/// Compact classified case-file header displaying round index, mood pill, and a
/// 5-stage investigation progress rail derived purely from [ImpostorPhase].
class DossierCaseHeader extends StatelessWidget {
  const DossierCaseHeader({
    super.key,
    required this.roundNumber,
    required this.mood,
    required this.phase,
  });

  final int roundNumber;
  final PartyMood mood;
  final ImpostorPhase phase;

  static const _stages = ['BRIEF', 'CLUES', 'DEBATE', 'VOTE', 'VERDICT'];

  int get _activeStageIndex => switch (phase) {
    ImpostorPhase.roleHandoff || ImpostorPhase.roleReveal => 0,
    ImpostorPhase.clueDiscussion => 1,
    ImpostorPhase.discussion => 2,
    ImpostorPhase.voteHandoff ||
    ImpostorPhase.voting ||
    ImpostorPhase.readyToReveal => 3,
    ImpostorPhase.accusationReveal ||
    ImpostorPhase.impostorGuess ||
    ImpostorPhase.roundResult => 4,
  };

  Color get _stageAccent => switch (_activeStageIndex) {
    0 => AppColors.arcadeMint,
    1 => AppColors.electricPurple,
    2 || 3 => AppColors.coral,
    _ => AppColors.lime,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeIdx = _activeStageIndex;
    final accent = _stageAccent;
    final caseCode = roundNumber.toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm + 4,
        AppSpacing.sm,
        AppSpacing.sm + 4,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: NoirPalette.slateRecessed,
        ),
        borderRadius: BorderRadius.circular(AppRadius.button),
        border: Border.all(color: accent.withValues(alpha: 0.36), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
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
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Icon(
                        Icons.folder_special_rounded,
                        size: 13,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs + 3),
                    Text(
                      'CASE #$caseCode',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.warmCream,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    Text(
                      '· Round $roundNumber',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.subtleCream,
                        fontWeight: FontWeight.w600,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfacePurpleBright.withValues(
                      alpha: 0.85,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: AppColors.warmAmber.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 11,
                        color: AppColors.warmAmber,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${mood.label} vibe',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.warmCream,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var i = 0; i < _stages.length; i++) ...[
                Expanded(
                  child: _StagePip(
                    label: _stages[i],
                    isCompleted: i < activeIdx,
                    isActive: i == activeIdx,
                    accent: accent,
                  ),
                ),
                if (i + 1 < _stages.length)
                  Container(
                    width: 8,
                    height: 1.5,
                    margin: const EdgeInsets.only(bottom: 13),
                    color: i < activeIdx
                        ? AppColors.lime.withValues(alpha: 0.65)
                        : AppColors.outlineDark.withValues(alpha: 0.75),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StagePip extends StatelessWidget {
  const _StagePip({
    required this.label,
    required this.isCompleted,
    required this.isActive,
    required this.accent,
  });

  final String label;
  final bool isCompleted;
  final bool isActive;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final barColor = isActive
        ? accent
        : isCompleted
        ? AppColors.lime.withValues(alpha: 0.78)
        : AppColors.outlineDark.withValues(alpha: 0.65);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: AppMotion.effectiveDuration(context, AppMotion.fast),
          height: isActive ? 4 : 3,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.55),
                      blurRadius: 6,
                    ),
                  ]
                : null,
          ),
        ),
        const SizedBox(height: 3.5),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: 8.6,
            letterSpacing: 0.45,
            fontWeight: isActive ? FontWeight.w900 : FontWeight.w700,
            color: isActive
                ? accent
                : isCompleted
                ? AppColors.mutedCream
                : AppColors.subtleCream.withValues(alpha: 0.62),
          ),
        ),
      ],
    );
  }
}

/// Anonymous ballot-box status bar used during secret suspect voting.
///
/// Never exposes voter choices or partial tallies.
class DossierBallotTracker extends StatelessWidget {
  const DossierBallotTracker({
    super.key,
    required this.lockedCount,
    required this.totalVoters,
  });

  final int lockedCount;
  final int totalVoters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allLocked = totalVoters > 0 && lockedCount >= totalVoters;
    final progress = totalVoters > 0
        ? (lockedCount / totalVoters).clamp(0.0, 1.0)
        : 0.0;
    final accent = allLocked ? AppColors.lime : AppColors.coral;

    return Semantics(
      label: '$lockedCount of $totalVoters secret suspect votes locked',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md - 2,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: allLocked
                ? const [Color(0xFF1A2D26), Color(0xFF111728)]
                : const [Color(0xFF331121), Color(0xFF150E24)],
          ),
          borderRadius: BorderRadius.circular(AppRadius.button),
          border: Border.all(color: accent.withValues(alpha: 0.55), width: 1.3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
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
                      Icon(
                        allLocked
                            ? Icons.verified_user_rounded
                            : Icons.lock_outline_rounded,
                        size: 14,
                        color: accent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$lockedCount OF $totalVoters VOTES LOCKED',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.warmCream,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          fontSize: 10.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.obsidian.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: accent.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      allLocked ? 'SEALED' : 'ANONYMOUS',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontSize: 8.8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (var i = 0; i < totalVoters; i++) ...[
                  Expanded(
                    child: AnimatedContainer(
                      duration: AppMotion.effectiveDuration(
                        context,
                        AppMotion.fast,
                      ),
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        gradient: i < lockedCount
                            ? LinearGradient(
                                colors: allLocked
                                    ? const [
                                        AppColors.arcadeMint,
                                        AppColors.lime,
                                      ]
                                    : const [
                                        AppColors.coral,
                                        AppColors.warmAmber,
                                      ],
                              )
                            : null,
                        color: i < lockedCount
                            ? null
                            : i == lockedCount
                            ? AppColors.coral.withValues(alpha: 0.28)
                            : AppColors.obsidian.withValues(alpha: 0.75),
                        border: Border.all(
                          color: i < lockedCount
                              ? accent.withValues(alpha: 0.9)
                              : i == lockedCount
                              ? AppColors.coral.withValues(alpha: 0.75)
                              : AppColors.outlineDark.withValues(alpha: 0.8),
                          width: 0.9,
                        ),
                      ),
                    ),
                  ),
                  if (i + 1 < totalVoters) const SizedBox(width: 4),
                ],
              ],
            ),
            if (totalVoters == 0)
              LinearProgressIndicator(value: progress, minHeight: 6),
          ],
        ),
      ),
    );
  }
}

/// Compact eyebrow header pairing a detective icon with tracked uppercase copy.
class NoirSectionTag extends StatelessWidget {
  const NoirSectionTag({
    super.key,
    required this.icon,
    required this.label,
    this.color = AppColors.arcadeMint,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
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
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.9,
                    fontSize: 10.2,
                  ),
                ),
              ),
            ],
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Aggregated noir suspect vote tally board using standard competition ranking
/// (`#1`, `#1`, `#3`). Displays counts only — never individual voter mappings.
class NoirTallyBoard extends StatelessWidget {
  const NoirTallyBoard({
    super.key,
    required this.tallies,
    required this.maxPossibleVotes,
    this.highlightedPlayerIds = const {},
    this.highlightBadgeLabel = 'HOT SEAT',
    this.title = 'CASE BALLOT TALLY',
    this.revealFactor = 1.0,
  });

  final List<PlayerVoteTally> tallies;
  final int maxPossibleVotes;
  final Set<String> highlightedPlayerIds;
  final String highlightBadgeLabel;
  final String title;
  final double revealFactor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ranks = noirCompetitionRanks(tallies);
    final denominator = maxPossibleVotes > 0 ? maxPossibleVotes : 1;

    return ArcadeSurface(
      accentColor: AppColors.outlineBright,
      borderWidth: 1.3,
      glowAlpha: 0.12,
      gradientColors: NoirPalette.slateCard,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NoirSectionTag(
            icon: Icons.bar_chart_rounded,
            label: title,
            color: AppColors.mutedCream,
            trailing: Text(
              'ANONYMOUS TOTALS',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.subtleCream,
                fontSize: 9,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          for (var i = 0; i < tallies.length; i++)
            _TallyRow(
              tally: tallies[i],
              rank: ranks[i],
              denominator: denominator,
              isHighlighted: highlightedPlayerIds.contains(
                tallies[i].player.id,
              ),
              highlightBadgeLabel: highlightBadgeLabel,
              rowProgress: _staggerProgress(i, tallies.length, revealFactor),
              isLast: i + 1 == tallies.length,
            ),
        ],
      ),
    );
  }

  double _staggerProgress(int index, int count, double factor) {
    if (factor >= 0.999) return 1.0;
    final start = (index / math.max(count, 1)) * 0.42;
    final raw = ((factor - start) / 0.58).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(raw);
  }
}

class _TallyRow extends StatelessWidget {
  const _TallyRow({
    required this.tally,
    required this.rank,
    required this.denominator,
    required this.isHighlighted,
    required this.highlightBadgeLabel,
    required this.rowProgress,
    required this.isLast,
  });

  final PlayerVoteTally tally;
  final int rank;
  final int denominator;
  final bool isHighlighted;
  final String highlightBadgeLabel;
  final double rowProgress;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratio = (tally.votes / denominator).clamp(0.0, 1.0) * rowProgress;
    final voteLabel = '${tally.votes} ${tally.votes == 1 ? 'vote' : 'votes'}';

    return Opacity(
      opacity: (0.25 + 0.75 * rowProgress).clamp(0.0, 1.0),
      child: Container(
        margin: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 3,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isHighlighted
              ? AppColors.coral.withValues(alpha: 0.14)
              : AppColors.obsidian.withValues(alpha: 0.52),
          borderRadius: BorderRadius.circular(AppRadius.button - 2),
          border: Border.all(
            color: isHighlighted
                ? AppColors.coral.withValues(alpha: 0.78)
                : AppColors.outlineDark.withValues(alpha: 0.68),
            width: isHighlighted ? 1.4 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    '#$rank',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isHighlighted
                          ? AppColors.coral
                          : AppColors.subtleCream,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                PlayerAvatar(
                  nickname: tally.player.nickname,
                  avatarIndex: tally.player.avatarIndex,
                  size: 30,
                  highlighted: isHighlighted,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          tally.player.nickname,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: isHighlighted
                                ? AppColors.white
                                : AppColors.warmCream,
                            fontWeight: isHighlighted
                                ? FontWeight.w800
                                : FontWeight.w700,
                          ),
                        ),
                      ),
                      if (isHighlighted) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.coral,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            highlightBadgeLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.obsidian,
                              fontSize: 8.3,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  voteLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: isHighlighted
                        ? AppColors.coral
                        : tally.votes > 0
                        ? AppColors.warmCream
                        : AppColors.subtleCream,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: Container(
                height: 6,
                width: double.infinity,
                color: AppColors.obsidian.withValues(alpha: 0.82),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: tally.votes == 0 ? 0.0 : math.max(ratio, 0.05),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isHighlighted
                            ? const [AppColors.coral, AppColors.warmAmber]
                            : const [
                                AppColors.electricPurple,
                                AppColors.arcadeMint,
                              ],
                      ),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
