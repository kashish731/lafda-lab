import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/assets/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/sticker_stamp.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/models/game_definition.dart';

/// Bespoke live TV game-show discovery showcase for *Who's That?*.
///
/// Centered vertical broadcast composition over crossing Electric Purple and
/// Neon Lime spotlights, starring an illuminated tilted teaser prompt marquee
/// floating directly above an expressive 4-contestant mascot avatar bench.
class WhosThatShowcaseCard extends StatefulWidget {
  const WhosThatShowcaseCard({
    super.key,
    required this.game,
    required this.selected,
    required this.onSelect,
    required this.onPreview,
    required this.onPlay,
  });

  final GameDefinition game;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onPreview;
  final VoidCallback onPlay;

  @override
  State<WhosThatShowcaseCard> createState() => _WhosThatShowcaseCardState();
}

class _WhosThatShowcaseCardState extends State<WhosThatShowcaseCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = widget.selected;
    final radius = BorderRadius.circular(22);
    final standard = AppMotion.effectiveDuration(context, AppMotion.standard);

    return Semantics(
      selected: selected,
      label: '${widget.game.title}. ${widget.game.tagline}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: TactilePress(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: AnimatedContainer(
              key: const Key('library-card-whosThat'),
              duration: standard,
              curve: AppMotion.standardCurve,
              decoration: BoxDecoration(
                borderRadius: radius,
                color: const Color(0xFF170E36),
                border: Border.all(
                  color: selected
                      ? AppColors.lime
                      : AppColors.electricPurple.withValues(
                          alpha: _hovered ? 0.9 : 0.62,
                        ),
                  width: selected ? 2.5 : 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: selected
                        ? AppColors.purpleLedge
                        : const Color(0xFF0A0618),
                    offset: Offset(0, selected ? 5.5 : 4),
                    blurRadius: 0,
                  ),
                  AppShadows.neonGlow(
                    selected ? AppColors.lime : AppColors.electricPurple,
                    alpha: selected ? 0.30 : (_hovered ? 0.28 : 0.16),
                    blur: selected ? 28 : 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(19.5),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      AppFeedbackScope.maybeRead(context)?.playSelect();
                      widget.onSelect();
                    },
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Opacity(
                            opacity: 0.42,
                            child: Image.asset(
                              AppAssets.bgStudioShow,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              filterQuality: FilterQuality.medium,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                        // Crossing TV spotlight cones painted over stage backdrop.
                        const Positioned.fill(
                          child: IgnorePointer(
                            child: RepaintBoundary(
                              child: CustomPaint(
                                painter: _StudioBeamsPainter(),
                              ),
                            ),
                          ),
                        ),
                        // Dark gradient anchor at bottom so copy stays crisp.
                        const Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x18170E36),
                                    Color(0x55170E36),
                                    Color(0xF0120B2B),
                                  ],
                                  stops: [0.0, 0.48, 0.78],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md + 2,
                            AppSpacing.sm + 5,
                            AppSpacing.md + 2,
                            AppSpacing.md + 2,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Top broadcast live-bug + stamp header.
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.obsidian.withValues(
                                          alpha: 0.72,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.pill,
                                        ),
                                        border: Border.all(
                                          color: AppColors.coral.withValues(
                                            alpha: 0.75,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 6,
                                            height: 6,
                                            decoration: const BoxDecoration(
                                              color: AppColors.coral,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              'ON AIR · 5 ROUNDS',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    fontSize: 9,
                                                    letterSpacing: 0.8,
                                                    color: AppColors.warmCream,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: StickerStamp(
                                      icon: selected
                                          ? Icons.check_rounded
                                          : null,
                                      label: selected
                                          ? 'SELECTED'
                                          : 'ROAST VOTE',
                                      backgroundColor: AppColors.lime,
                                      fontSize: 9.4,
                                      angle: 0.03,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md - 2),

                              // Illuminated tilted broadcast prompt billboard.
                              AnimatedScale(
                                scale: (selected || _hovered) ? 1.02 : 1.0,
                                duration: standard,
                                curve: AppMotion.arcadeBounce,
                                child: Transform.rotate(
                                  angle: -0.018,
                                  child: _PromptBillboard(selected: selected),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md - 2),

                              // Expressive 4-contestant panel bench with vote meters.
                              const ExcludeSemantics(child: _ContestantBench()),
                              const SizedBox(height: AppSpacing.md),

                              // Centered studio marquee title & punchy description.
                              Text(
                                widget.game.title,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontSize: 27,
                                  height: 1.04,
                                  color: AppColors.white,
                                  shadows: AppShadows.displayTextDepth,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Drop a cheeky question, lock anonymous votes, '
                                'and put the crowd favourite in the hot seat.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.warmCream.withValues(
                                    alpha: 0.88,
                                  ),
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm + 4),

                              // 3-segment live show beat strip.
                              const _ShowBeatsRibbon(),
                              const SizedBox(height: AppSpacing.md),

                              // Footer controls.
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${widget.game.minPlayers}–${widget.game.maxPlayers} '
                                      'players · Private votes',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            fontSize: 11.4,
                                            color: AppColors.mutedCream,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    key: const Key('library-preview-whosThat'),
                                    onTap: () {
                                      AppFeedbackScope.maybeRead(context)
                                          ?.playSelect();
                                      widget.onPreview();
                                    },
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.pill,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.electricPurple
                                            .withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.pill,
                                        ),
                                        border: Border.all(
                                          color: AppColors.electricPurple
                                              .withValues(alpha: 0.72),
                                        ),
                                      ),
                                      child: Text(
                                        'Peek',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              fontSize: 10.5,
                                              letterSpacing: 0.4,
                                              color: AppColors.warmCream,
                                            ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    key: const Key('library-play-whosThat'),
                                    onTap: () {
                                      AppFeedbackScope.maybeRead(context)
                                          ?.playButtonTap();
                                      widget.onPlay();
                                    },
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.pill,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 13,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: AppGradients.buttonFace(
                                          AppGradients.limeButtonColors,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.pill,
                                        ),
                                        boxShadow: [
                                          AppShadows.stickerDrop,
                                          AppShadows.neonGlow(
                                            AppColors.lime,
                                            alpha: 0.4,
                                            blur: 12,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'HOST IT',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  fontSize: 10.5,
                                                  letterSpacing: 0.8,
                                                  color: AppColors.obsidian,
                                                ),
                                          ),
                                          const SizedBox(width: 2),
                                          const Icon(
                                            Icons.play_arrow_rounded,
                                            size: 14,
                                            color: AppColors.obsidian,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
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
      ),
    );
  }
}

class _PromptBillboard extends StatelessWidget {
  const _PromptBillboard({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5931CC), Color(0xFF2B146E)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: selected
              ? AppColors.lime
              : AppColors.lime.withValues(alpha: 0.65),
          width: 1.8,
        ),
        boxShadow: [
          const BoxShadow(
            color: Color(0xC8090612),
            offset: Offset(0, 4.5),
            blurRadius: 0,
          ),
          AppShadows.neonGlow(
            AppColors.electricPurple,
            alpha: 0.44,
            blur: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Row of mini stage vanity bulb dots across top bezel.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 9; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i.isEven
                        ? AppColors.lime
                        : AppColors.warmCream.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            "WHO'S MOST LIKELY TO...",
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 9.6,
              letterSpacing: 1.25,
              color: AppColors.lime,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '"Turn a 10-minute coffee run into a 3-hour plot twist?"',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 15,
              height: 1.24,
              color: AppColors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContestantBench extends StatelessWidget {
  const _ContestantBench();

  static const _seats = [
    (0, '1', 14.0, false),
    (2, '3', 26.0, true),
    (4, '1', 14.0, false),
    (1, '0', 8.0, false),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (avatarIndex, votes, barH, isLead) in _seats)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlayerAvatar(
                nickname: playerAvatarNames[avatarIndex],
                avatarIndex: avatarIndex,
                size: isLead ? 48 : 38,
                isHost: isLead,
                highlighted: isLead,
              ),
              const SizedBox(height: 6),
              Container(
                width: isLead ? 48 : 38,
                height: barH,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: isLead
                        ? [
                            AppColors.lime,
                            AppColors.lime.withValues(alpha: 0.48),
                          ]
                        : [
                            AppColors.electricPurple.withValues(alpha: 0.85),
                            AppColors.electricPurple.withValues(alpha: 0.22),
                          ],
                  ),
                ),
                child: barH >= 14
                    ? Text(
                        votes,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: isLead
                              ? AppColors.obsidian
                              : AppColors.warmCream,
                        ),
                      )
                    : null,
              ),
            ],
          ),
      ],
    );
  }
}

class _ShowBeatsRibbon extends StatelessWidget {
  const _ShowBeatsRibbon();

  @override
  Widget build(BuildContext context) {
    Widget beat(IconData icon, String text) {
      return Expanded(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: AppColors.lime),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 9.8,
                  letterSpacing: 0.25,
                  color: AppColors.warmCream,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: AppColors.electricPurple.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          beat(Icons.lock_rounded, 'Secret vote'),
          Icon(
            Icons.chevron_right_rounded,
            size: 14,
            color: AppColors.subtleCream,
          ),
          beat(Icons.auto_awesome_rounded, 'Big reveal'),
          Icon(
            Icons.chevron_right_rounded,
            size: 14,
            color: AppColors.subtleCream,
          ),
          beat(Icons.record_voice_over_rounded, 'Defend'),
        ],
      ),
    );
  }
}

class _StudioBeamsPainter extends CustomPainter {
  const _StudioBeamsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    void cone(Offset top, Offset left, Offset right, Color color) {
      final path = Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromLTRB(0, 0, size.width, size.height * 0.8)),
      );
    }

    cone(
      Offset(size.width * 0.14, -10),
      Offset(size.width * 0.28, size.height * 0.72),
      Offset(size.width * 0.78, size.height * 0.62),
      AppColors.lime.withValues(alpha: 0.15),
    );
    cone(
      Offset(size.width * 0.86, -10),
      Offset(size.width * 0.22, size.height * 0.62),
      Offset(size.width * 0.72, size.height * 0.72),
      AppColors.electricPurple.withValues(alpha: 0.28),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
